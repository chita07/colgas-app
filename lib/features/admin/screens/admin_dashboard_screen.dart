import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/providers/orders_provider.dart';
import '../../shared/models/order_model.dart';


class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Pedidos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historial',
            onPressed: () => context.push('/admin/historial'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) context.go('/');
            },
          ),
        ],
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (orders) {
          final activos = ref.read(ordersProvider.notifier).activeOrders;
          return activos.isEmpty
              ? _EmptyState()
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(ordersProvider.future),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: activos.length,
                    itemBuilder: (context, i) {
                      return _PedidoAdminCard(order: activos[i]);
                    },
                  ),
                );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('Sin pedidos activos',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Los nuevos pedidos aparecerán aquí',
              style: TextStyle(color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

class _PedidoAdminCard extends ConsumerWidget {
  final Order order;

  const _PedidoAdminCard({required this.order});

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'pendiente':
        return AppTheme.errorColor;
      case 'en_camino':
        return AppTheme.warning;
      default:
        return AppTheme.success;
    }
  }

  String _tiempoRelativo(DateTime ts) {
    final diff = DateTime.now().difference(ts);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    return 'Hace ${diff.inHours} h';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _estadoColor(order.estado);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          // Cabecera coloreada
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    order.estadoLabel.toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const Spacer(),
                Icon(Icons.access_time,
                    size: 14, color: AppTheme.textSecondary),
                const SizedBox(width: 4),
                Text(_tiempoRelativo(order.timestamp),
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),

          // Cuerpo
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info del cliente
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFE8EAF6),
                      child: Icon(Icons.person, color: AppTheme.secondary),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.nombreCliente,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        Text('+57 ${order.celular}',
                            style: const TextStyle(
                                fontSize: 13, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),

                // Detalle del pedido con imagen
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Image.asset(
                        'assets/images/cilindro_${order.tipoCilindro}.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.propane_tank,
                            size: 24,
                            color: AppTheme.primary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('Cilindro ${order.tipoCilindro} lb',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(order.precioFormateado,
                        style: const TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.bold)),
                  ],
                ),

                const SizedBox(height: 16),

                // Botones de acción
                Row(
                  children: [
                    // Ver en Maps (si tiene ubicación)
                    if (order.tieneUbicacion)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final url = Uri.parse(
                                'https://www.google.com/maps/search/?api=1&query=${order.lat},${order.lng}');
                            if (await canLaunchUrl(url)) launchUrl(url);
                          },
                          icon: const Icon(Icons.map, size: 16),
                          label: const Text('Ver Mapa'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                          ),
                        ),
                      ),
                    if (order.tieneUbicacion) const SizedBox(width: 10),

                    // Cambiar estado
                    Expanded(
                      flex: 2,
                      child: _BotonEstado(order: order),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonEstado extends ConsumerWidget {
  final Order order;

  const _BotonEstado({required this.order});

  Future<void> _marcarEntregado(BuildContext context, WidgetRef ref) async {
    // Mostrar diálogo de medio de pago antes de confirmar entrega
    final String? medioPago = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.payments_outlined,
                  size: 56, color: AppTheme.success),
              const SizedBox(height: 16),
              const Text(
                '¿Cómo pagó el cliente?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Selecciona el medio de pago para registrar la entrega',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              // Efectivo
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'efectivo'),
                  icon: const Text('💵', style: TextStyle(fontSize: 20)),
                  label: const Text(
                    'Efectivo',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Nequi
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'nequi'),
                  icon: const Text('📱', style: TextStyle(fontSize: 20)),
                  label: const Text(
                    'Nequi',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6A0080),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );

    // Si seleccionó un medio de pago, ejecutar la actualización
    if (medioPago != null) {
      await ref.read(ordersProvider.notifier).updateOrderStatus(
            order.id,
            'entregado',
            medioPago: medioPago,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String label;
    Color color;
    String? nuevoEstado;

    if (order.estado == 'pendiente') {
      label = '🚀 Marcar En Camino';
      color = AppTheme.primary;
      nuevoEstado = 'en_camino';
    } else if (order.estado == 'en_camino') {
      label = '✅ Marcar Entregado';
      color = AppTheme.success;
      nuevoEstado = 'entregado';
    } else {
      label = 'Entregado';
      color = Colors.grey;
      nuevoEstado = null;
    }

    return ElevatedButton(
      onPressed: nuevoEstado == null
          ? null
          : () async {
              if (nuevoEstado == 'entregado') {
                // Mostrar diálogo de pago
                await _marcarEntregado(context, ref);
              } else {
                // Para "en_camino", actualizar directamente
                await ref
                    .read(ordersProvider.notifier)
                    .updateOrderStatus(order.id, nuevoEstado!);
              }
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        minimumSize: const Size(0, 40),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
    );
  }
}
