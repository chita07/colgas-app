import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'features/shared/screens/rol_selector_screen.dart';

// Módulo Cliente
import 'features/cliente/screens/catalogo_screen.dart';
import 'features/cliente/screens/confirmar_pedido_screen.dart';
import 'features/cliente/screens/estado_pedido_screen.dart';
import 'features/cliente/screens/ingresa_numero_screen.dart';

// Módulo Admin
import 'features/admin/screens/admin_dashboard_screen.dart';
import 'features/admin/screens/admin_login_screen.dart';
import 'features/admin/screens/historial_screen.dart';

// Router sin redirect reactivo — el redirect reactivo causaba que el router
// se reconstruyera completamente (volviendo a '/') cada vez que
// activeOrderIdProvider cambiaba de valor.
final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      // ── Selector de Rol ──────────────────────────────────────────────────
      GoRoute(
        path: '/',
        builder: (context, state) => const RolSelectorScreen(),
      ),

      // ── Módulo Cliente ───────────────────────────────────────────────────
      GoRoute(
        path: '/cliente/numero',
        builder: (context, state) => const IngresaNumeroScreen(),
      ),
      GoRoute(
        path: '/cliente',
        builder: (context, state) => const CatalogoScreen(),
      ),
      GoRoute(
        path: '/cliente/confirmar',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ConfirmarPedidoScreen(
            tipo: extra['tipo'] as String,
            precio: extra['precio'] as double,
            titulo: extra['titulo'] as String,
          );
        },
      ),
      GoRoute(
        path: '/cliente/estado',
        builder: (context, state) => const EstadoPedidoScreen(),
      ),

      // ── Módulo Admin ─────────────────────────────────────────────────────
      GoRoute(
        path: '/admin/login',
        builder: (context, state) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/historial',
        builder: (context, state) => const HistorialScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Página no encontrada: ${state.uri}')),
    ),
  );
});

class ColgasApp extends ConsumerWidget {
  const ColgasApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'Colgas Delivery',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      routerConfig: router,
    );
  }
}
