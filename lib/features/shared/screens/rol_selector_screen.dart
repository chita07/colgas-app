import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/providers/orders_provider.dart';

class RolSelectorScreen extends ConsumerStatefulWidget {
  const RolSelectorScreen({super.key});

  @override
  ConsumerState<RolSelectorScreen> createState() => _RolSelectorScreenState();
}

class _RolSelectorScreenState extends ConsumerState<RolSelectorScreen> {
  int _tapCount = 0;
  DateTime? _lastTap;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Cargar el número guardado al inicio
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(celularProvider.notifier).load();
    });
  }

  void _handleLogoTap() {
    final now = DateTime.now();
    if (_lastTap != null &&
        now.difference(_lastTap!) > const Duration(seconds: 2)) {
      _tapCount = 0;
    }
    _lastTap = now;
    _tapCount++;

    if (_tapCount >= 5) {
      _tapCount = 0;
      
      final session = Supabase.instance.client.auth.currentSession;
      
      if (session != null) {
        // Ya tiene sesión iniciada, pasar directo
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🔐 Bienvenido nuevamente'),
            duration: Duration(seconds: 1),
            backgroundColor: AppTheme.primaryDark,
          ),
        );
        context.go('/admin');
      } else {
        // Pedir inicio de sesión
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🔐 Acceso administrador: Inicia sesión'),
            duration: Duration(seconds: 1),
            backgroundColor: AppTheme.primaryDark,
          ),
        );
        context.go('/admin/login');
      }
    }
  }

  Future<void> _pedirGas() async {
    final celularGuardado = ref.read(celularProvider);

    // Si no hay número guardado → ir a la pantalla de ingreso (primera vez)
    if (celularGuardado == null || celularGuardado.isEmpty) {
      context.go('/cliente/numero');
      return;
    }

    // Hay número guardado → verificar en Supabase si tiene pedido activo
    setState(() => _loading = true);
    try {
      final rows = await Supabase.instance.client
          .from('orders')
          .select('id, estado')
          .eq('celular', celularGuardado)
          .inFilter('estado', ['pendiente', 'en_camino'])
          .limit(1);

      if (!mounted) return;

      if (rows.isNotEmpty) {
        // Tiene pedido activo → restaurar y enviar a estado
        final activeId = rows.first['id'] as String;
        ref.read(activeOrderIdProvider.notifier).set(activeId);
        await ref.read(localStorageProvider).saveActiveOrderId(activeId);
        if (mounted) context.go('/cliente/estado');
      } else {
        // Sin pedido activo → catálogo normal
        if (mounted) context.go('/cliente');
      }
    } catch (_) {
      // Sin conexión → ir al catálogo de todas formas
      if (mounted) context.go('/cliente');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primary, AppTheme.primaryDark],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                // Logo — toque secreto 5 veces = admin
                GestureDetector(
                  onTap: _handleLogoTap,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/colgas_logo.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                const Text(
                  'Colgas Delivery',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Gas GLP a domicilio en Inírida',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 16,
                  ),
                ),

                const Spacer(flex: 2),

                // Botón principal
                SizedBox(
                  width: double.infinity,
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(color: Colors.white))
                      : ElevatedButton.icon(
                          onPressed: _pedirGas,
                          icon:
                              const Icon(Icons.local_fire_department, size: 26),
                          label: const Text(
                            'Pedir Gas Ahora',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primary,
                            minimumSize: const Size.fromHeight(62),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 0,
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                ),

                const SizedBox(height: 16),

                Text(
                  'Entrega rápida · Gas certificado · Inírida',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 13,
                  ),
                ),

                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

