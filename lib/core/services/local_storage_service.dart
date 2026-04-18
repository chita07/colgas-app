import 'package:shared_preferences/shared_preferences.dart';
import '../../features/shared/models/order_model.dart';

class LocalStorageService {
  static const _ordersKey = 'colgas_orders';
  static const _activeOrderIdKey = 'colgas_active_order_id';
  static const _celularKey = 'colgas_celular_usuario';

  /// Guarda la lista completa de pedidos
  Future<void> saveOrders(List<Order> orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ordersKey, Order.encode(orders));
  }

  /// Carga todos los pedidos guardados
  Future<List<Order>> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ordersKey);
    if (raw == null || raw.isEmpty) return [];
    return Order.decode(raw);
  }

  /// Guarda el ID del pedido activo del cliente
  Future<void> saveActiveOrderId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_activeOrderIdKey);
    } else {
      await prefs.setString(_activeOrderIdKey, id);
    }
  }

  /// Obtiene el ID del pedido activo del cliente (persistente entre reinicios)
  Future<String?> loadActiveOrderId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeOrderIdKey);
  }

  /// Guarda el número de celular del usuario (persiste entre reinicios)
  Future<void> saveCelular(String celular) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_celularKey, celular);
  }

  /// Obtiene el número de celular guardado (null si es la primera vez)
  Future<String?> loadCelular() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_celularKey);
  }

  /// Borra todo (útil para pruebas)
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
