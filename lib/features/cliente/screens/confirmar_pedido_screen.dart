import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/providers/orders_provider.dart';

class ConfirmarPedidoScreen extends ConsumerStatefulWidget {
  final String tipo;
  final double precio;
  final String titulo;

  const ConfirmarPedidoScreen({
    super.key,
    required this.tipo,
    required this.precio,
    required this.titulo,
  });

  @override
  ConsumerState<ConfirmarPedidoScreen> createState() =>
      _ConfirmarPedidoScreenState();
}

class _ConfirmarPedidoScreenState
    extends ConsumerState<ConfirmarPedidoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _celularCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _celularCtrl.dispose();
    super.dispose();
  }

  String get _precioFormateado {
    final str = widget.precio.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return '\$${buffer.toString()} COP';
  }

  Future<void> _confirmar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final celular = _celularCtrl.text.trim();
      final notifier = ref.read(ordersProvider.notifier);

      // ── Verificar si ya tiene un pedido activo con ese celular ──────────
      final existing = await notifier.findActiveOrderByCelular(celular);
      if (existing != null && mounted) {
        // Restaurar el pedido activo encontrado
        ref.read(activeOrderIdProvider.notifier).set(existing.id);
        await ref.read(localStorageProvider).saveActiveOrderId(existing.id);

        // Mostrar aviso
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icono grande de advertencia
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      size: 48,
                      color: AppTheme.warning,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '¡Ya tienes un pedido\nen camino!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'El número $celular ya tiene un pedido de Cilindro ${existing.tipoCilindro} lb en estado "${existing.estadoLabel}".',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.warning,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Ver mi pedido',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        if (mounted) context.go('/cliente/estado');
        return;
      }

      // ── Crear nuevo pedido ─────────────────────────────────────────────
      // Guardar el número para futuros inicios de la app
      await ref.read(celularProvider.notifier).save(celular);

      await notifier.createOrder(
        tipoCilindro: widget.tipo,
        precio: widget.precio,
        celular: celular,
        nombreCliente: 'Cliente App',
      );

      if (mounted) context.go('/cliente/estado');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al crear el pedido: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar Pedido')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Resumen del pedido
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 140,
                        child: Image.asset(
                          'assets/images/cilindro_${widget.tipo}.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(widget.titulo,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(
                        _precioFormateado,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Celular obligatorio
              const Text(
                '📱 Número de Celular',
                style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Requerido para coordinar la entrega',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _celularCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 10,
                decoration: const InputDecoration(
                  hintText: '3XX XXX XXXX',
                  prefixIcon: Icon(Icons.phone),
                  prefixText: '+57 ',
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) {
                    return 'El número de celular es obligatorio';
                  }
                  if (val.length < 10) {
                    return 'Ingresa un número válido de 10 dígitos';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 8),

              // Nota GPS
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.gps_fixed,
                        size: 18, color: AppTheme.secondary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Detectaremos tu ubicación automáticamente para guiar al repartidor.',
                        style: TextStyle(
                            fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Botón confirmar
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: _confirmar,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Confirmar Pedido'),
                    ),

              const SizedBox(height: 16),
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
