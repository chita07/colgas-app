import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../core/theme/app_theme.dart';
import '../../shared/providers/orders_provider.dart';
import '../../shared/models/order_model.dart';

class EstadoPedidoScreen extends ConsumerStatefulWidget {
  const EstadoPedidoScreen({super.key});

  @override
  ConsumerState<EstadoPedidoScreen> createState() => _EstadoPedidoScreenState();
}

class _EstadoPedidoScreenState extends ConsumerState<EstadoPedidoScreen> {
  Timer? _timer;
  int _segundosTranscurridos = 0;

  @override
  void initState() {
    super.initState();
    // Timer que actualiza el tiempo cada segundo
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _segundosTranscurridos++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeOrderId = ref.watch(activeOrderIdProvider);
    final ordersAsync = ref.watch(ordersProvider);

    // Si no hay pedido activo, volver al catálogo
    if (activeOrderId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/cliente');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ordersAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (orders) {
        Order? pedido;
        try {
          pedido = orders.firstWhere((o) => o.id == activeOrderId);
        } catch (_) {
          pedido = null;
        }

        // Si el pedido aún no aparece, mostrar loading en vez de redirigir
        // inmediatamente (el stream puede estar propagando los datos)
        if (pedido == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final notifier = ref.read(ordersProvider.notifier);
        final minutosEstimados = notifier.estimatedMinutes();
        final minutosTranscurridos = _segundosTranscurridos ~/ 60;
        final minutosRestantes =
            (minutosEstimados - minutosTranscurridos).clamp(0, minutosEstimados);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Estado del Pedido'),
            automaticallyImplyLeading: false, // No puede salir con la flecha
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Ícono central con imagen del cilindro
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: pedido.estado == 'entregado'
                        ? AppTheme.success.withValues(alpha: 0.1)
                        : AppTheme.primary.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: pedido.estado == 'entregado'
                      ? const Icon(Icons.check_circle,
                          size: 80, color: AppTheme.success)
                      : Padding(
                          padding: const EdgeInsets.all(20),
                          child: Image.asset(
                            'assets/images/cilindro_${pedido.tipoCilindro}.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                                Icons.delivery_dining,
                                size: 80,
                                color: AppTheme.primary),
                          ),
                        ),
                ),
                const SizedBox(height: 24),

                // Título de estado
                Text(
                  pedido.estado == 'entregado'
                      ? '¡Pedido Entregado!'
                      : '🚀 Tu pedido va en camino',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  pedido.estado == 'entregado'
                      ? 'Gracias por usar Colgas Delivery'
                      : 'El repartidor está llevando tu gas',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 15, color: AppTheme.textSecondary),
                ),

                const SizedBox(height: 28),

                // Card de info del pedido
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _InfoRow(
                            icon: Icons.propane_tank,
                            label: 'Cilindro',
                            value:
                                '${pedido.tipoCilindro} lb — ${pedido.precioFormateado}'),
                        const Divider(height: 24),
                        _InfoRow(
                            icon: Icons.phone,
                            label: 'Celular registrado',
                            value: pedido.celular),
                        if (pedido.tieneUbicacion) ...[
                          const Divider(height: 24),
                          _InfoRow(
                              icon: Icons.gps_fixed,
                              label: 'Ubicación',
                              value: 'GPS detectado ✓'),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Tiempo estimado
                if (pedido.estado != 'entregado')
                  Card(
                    color: AppTheme.primary.withValues(alpha: 0.06),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text('⏱ Tiempo estimado de llegada',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text(
                            '$minutosRestantes min',
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primary,
                            ),
                          ),
                          Text(
                            'Basado en pedidos activos en cola',
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 28),

                // Estado tipo stepper
                _EstadoStepper(estado: pedido.estado),

                const SizedBox(height: 32),

                // Botón pedir otro gas
                OutlinedButton.icon(
                  onPressed: () {
                    // Limpiar pedido activo pero sin borrar historial
                    ref.read(activeOrderIdProvider.notifier).clear();
                    context.go('/cliente');
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Pedir otro cilindro'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Volver al inicio'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppTheme.primary),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
            Text(value,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );
  }
}

class _EstadoStepper extends StatelessWidget {
  final String estado;

  const _EstadoStepper({required this.estado});

  @override
  Widget build(BuildContext context) {
    final estados = ['pendiente', 'en_camino', 'entregado'];
    final labels = ['Pendiente', 'En camino', 'Entregado'];
    final icons = [Icons.access_time, Icons.delivery_dining, Icons.check_circle];
    final idx = estados.indexOf(estado);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(estados.length, (i) {
        final done = i <= idx;
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  if (i > 0)
                    Expanded(
                        child: Container(
                            height: 2,
                            color:
                                done ? AppTheme.success : Colors.grey.shade300)),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: done ? AppTheme.success : Colors.grey.shade300,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icons[i],
                        size: 18,
                        color: done ? Colors.white : Colors.grey.shade500),
                  ),
                  if (i < estados.length - 1)
                    Expanded(
                        child: Container(
                            height: 2,
                            color: i < idx
                                ? AppTheme.success
                                : Colors.grey.shade300)),
                ],
              ),
              const SizedBox(height: 6),
              Text(labels[i],
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          done ? FontWeight.bold : FontWeight.normal,
                      color: done ? AppTheme.success : AppTheme.textSecondary)),
            ],
          ),
        );
      }),
    );
  }
}
