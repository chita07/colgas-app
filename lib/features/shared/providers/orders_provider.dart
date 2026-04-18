import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order_model.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../core/services/location_service.dart';

// ── Providers de servicios ──────────────────────────────────────────────────
final localStorageProvider = Provider<LocalStorageService>(
  (_) => LocalStorageService(),
);
final locationServiceProvider = Provider<LocationService>(
  (_) => LocationService(),
);

// ── Provider principal de pedidos ───────────────────────────────────────────
final ordersProvider = AsyncNotifierProvider<OrdersNotifier, List<Order>>(
  OrdersNotifier.new,
);

// ── ID del pedido activo del cliente (persiste entre reinicios) ─────────────
final activeOrderIdProvider = NotifierProvider<ActiveOrderIdNotifier, String?>(
  ActiveOrderIdNotifier.new,
);

class ActiveOrderIdNotifier extends Notifier<String?> {
  @override
  String? build() => null; // Se inicializa desde OrdersNotifier.build()

  void set(String? id) => state = id;
  void clear() => state = null;
}

// ── Número de celular del usuario (persiste entre reinicios) ─────────────────
final celularProvider = NotifierProvider<CelularNotifier, String?>(
  CelularNotifier.new,
);

class CelularNotifier extends Notifier<String?> {
  @override
  String? build() => null; // Se carga en RolSelectorScreen

  /// Guarda el número en memoria y en disco
  Future<void> save(String celular) async {
    await ref.read(localStorageProvider).saveCelular(celular);
    state = celular;
  }

  /// Carga el número desde disco (llamar al iniciar la app)
  Future<void> load() async {
    state = await ref.read(localStorageProvider).loadCelular();
  }

  void clear() => state = null;
}

class OrdersNotifier extends AsyncNotifier<List<Order>> {
  LocalStorageService get _storage => ref.read(localStorageProvider);
  static const _uuid = Uuid();
  final _supabase = Supabase.instance.client;

  /// Pedidos creados optimísticamente que aún no aparecen en el stream
  final Map<String, Order> _optimisticOrders = {};

  @override
  Future<List<Order>> build() async {
    // 1. Restaurar el pedido activo del almacenamiento local
    final activeId = await _storage.loadActiveOrderId();

    // 2. Si hay un ID guardado, verificar que siga activo en Supabase
    if (activeId != null) {
      try {
        final row = await _supabase
            .from('orders')
            .select('estado')
            .eq('id', activeId)
            .maybeSingle();
        if (row != null &&
            (row['estado'] == 'pendiente' || row['estado'] == 'en_camino')) {
          ref.read(activeOrderIdProvider.notifier).state = activeId;
        } else {
          // El pedido ya fue entregado o no existe → limpiar
          await _storage.saveActiveOrderId(null);
          ref.read(activeOrderIdProvider.notifier).state = null;
        }
      } catch (_) {
        // Sin conexión, confiar en el valor local
        ref.read(activeOrderIdProvider.notifier).state = activeId;
      }
    }

    // 3. Iniciar stream en tiempo real
    final completer = Completer<List<Order>>();

    final sub = _supabase.from('orders').stream(primaryKey: ['id']).listen(
      (data) {
        final streamOrders = data.map((json) {
          try {
            return Order.fromJson(json);
          } catch (_) {
            return null;
          }
        }).whereType<Order>().toList();

        // Remover del mapa optimista los que ya aparecieron en el stream
        final streamIds = streamOrders.map((o) => o.id).toSet();
        _optimisticOrders.removeWhere((id, _) => streamIds.contains(id));

        // Fusionar: pedidos del stream + optimistas que aún no llegaron
        final merged = [...streamOrders, ..._optimisticOrders.values];

        if (!completer.isCompleted) {
          completer.complete(merged);
        } else {
          state = AsyncValue.data(merged);
        }
      },
      onError: (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      },
    );

    ref.onDispose(() => sub.cancel());
    return completer.future;
  }

  // ── Pedidos activos ordenados por más antiguo ─────────────────────────────
  List<Order> get activeOrders {
    final all = state.value ?? [];
    return all
        .where((o) => o.estado == 'pendiente' || o.estado == 'en_camino')
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  // ── Historial ─────────────────────────────────────────────────────────────
  List<Order> get historialOrders {
    final all = state.value ?? [];
    return all.where((o) => o.estado == 'entregado').toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  // ── Tiempo estimado en minutos ────────────────────────────────────────────
  int estimatedMinutes() {
    final count = activeOrders.length;
    return count <= 1 ? 15 : count * 15;
  }

  // ── Verificar si un celular ya tiene pedido activo ────────────────────────
  Future<Order?> findActiveOrderByCelular(String celular) async {
    try {
      final rows = await _supabase
          .from('orders')
          .select()
          .eq('celular', celular)
          .inFilter('estado', ['pendiente', 'en_camino'])
          .limit(1);
      if (rows.isNotEmpty) {
        return Order.fromJson(rows.first);
      }
    } catch (_) {}
    return null;
  }

  // ── Crear nuevo pedido ────────────────────────────────────────────────────
  Future<Order> createOrder({
    required String tipoCilindro,
    required double precio,
    required String celular,
    required String nombreCliente,
  }) async {
    final location =
        await ref.read(locationServiceProvider).getCurrentLocation();

    final order = Order(
      id: _uuid.v4(),
      tipoCilindro: tipoCilindro,
      precio: precio,
      celular: celular,
      lat: location.lat,
      lng: location.lng,
      estado: 'pendiente',
      nombreCliente: nombreCliente,
      timestamp: DateTime.now(),
    );

    // 1. Guardar el ID activo PRIMERO (antes de cualquier await a Supabase)
    await _storage.saveActiveOrderId(order.id);
    ref.read(activeOrderIdProvider.notifier).state = order.id;

    // 2. Registrar como optimista para que el stream no lo borre
    _optimisticOrders[order.id] = order;

    // 3. Actualización optimista del estado local
    final current = List<Order>.from(state.value ?? []);
    current.add(order);
    state = AsyncValue.data(current);

    // 4. Insertar en Supabase (el stream sincronizará después)
    await _supabase.from('orders').insert(order.toJson());

    return order;
  }

  // ── Cambiar estado ────────────────────────────────────────────────────────
  Future<void> updateOrderStatus(
    String orderId,
    String nuevoEstado, {
    String? medioPago,
  }) async {
    // Preparar datos a actualizar
    final Map<String, dynamic> data = {'estado': nuevoEstado};
    if (medioPago != null) data['medioPago'] = medioPago;

    // Actualizar en Supabase
    await _supabase.from('orders').update(data).match({'id': orderId});

    // Si se entregó, limpiar el pedido activo del cliente
    if (nuevoEstado == 'entregado') {
      final activeId = ref.read(activeOrderIdProvider);
      if (activeId == orderId) {
        await _storage.saveActiveOrderId(null);
        ref.read(activeOrderIdProvider.notifier).state = null;
      }
    }
  }
}
