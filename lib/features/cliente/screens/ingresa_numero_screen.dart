import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/providers/orders_provider.dart';

/// Pantalla que se muestra SOLO la primera vez que el usuario entra.
/// Pide el número de celular, lo guarda localmente y valida si tiene
/// un pedido activo en Supabase antes de navegar.
class IngresaNumeroScreen extends ConsumerStatefulWidget {
  const IngresaNumeroScreen({super.key});

  @override
  ConsumerState<IngresaNumeroScreen> createState() =>
      _IngresaNumeroScreenState();
}

class _IngresaNumeroScreenState extends ConsumerState<IngresaNumeroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _celularCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _celularCtrl.dispose();
    super.dispose();
  }

  Future<void> _continuar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final celular = _celularCtrl.text.trim();

    // 1. Guardar el número en SharedPreferences y en el provider
    await ref.read(celularProvider.notifier).save(celular);

    // 2. Consultar Supabase si hay pedido activo con ese número
    try {
      final rows = await Supabase.instance.client
          .from('orders')
          .select('id, estado')
          .eq('celular', celular)
          .inFilter('estado', ['pendiente', 'en_camino'])
          .limit(1);

      if (rows.isNotEmpty && mounted) {
        // Hay pedido activo → restaurar y enviar a estado
        final activeId = rows.first['id'] as String;
        ref.read(activeOrderIdProvider.notifier).set(activeId);
        await ref.read(localStorageProvider).saveActiveOrderId(activeId);
        if (mounted) context.go('/cliente/estado');
        return;
      }
    } catch (_) {
      // Sin conexión → ir al catálogo de todas formas
    }

    // 3. Sin pedido activo → catálogo normal
    if (mounted) context.go('/cliente');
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/colgas_logo.png',
                      width: 80,
                      height: 80,
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text(
                    'Bienvenido',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ingresa tu número de celular\npara continuar',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Card con el formulario
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            '📱 Tu número de celular',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Solo lo pedimos una vez. Nos sirve para coordinar tus entregas.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _celularCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            maxLength: 10,
                            autofocus: true,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w600),
                            decoration: const InputDecoration(
                              hintText: '3XX XXX XXXX',
                              prefixText: '+57 ',
                              prefixStyle: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primary,
                              ),
                              prefixIcon: Icon(Icons.phone, size: 22),
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Ingresa tu número de celular';
                              }
                              if (val.length < 10) {
                                return 'El número debe tener 10 dígitos';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          _loading
                              ? const Center(child: CircularProgressIndicator())
                              : ElevatedButton.icon(
                                  onPressed: _continuar,
                                  icon: const Icon(
                                      Icons.local_fire_department,
                                      size: 22),
                                  label: const Text(
                                    'Pedir Gas Ahora',
                                    style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(56),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  Text(
                    'Entrega rápida · Gas certificado · Inírida',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
