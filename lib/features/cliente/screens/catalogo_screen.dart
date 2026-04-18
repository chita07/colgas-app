import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../shared/providers/orders_provider.dart';

class CatalogoScreen extends ConsumerWidget {
  const CatalogoScreen({super.key});

  static const _cilindros = [
    {'tipo': '33', 'titulo': 'Cilindro 33 lb', 'precio': 120000.0, 'desc': 'Ideal para hogares pequeños'},
    {'tipo': '40', 'titulo': 'Cilindro 40 lb', 'precio': 135000.0, 'desc': 'El más popular para familias'},
    {'tipo': '100', 'titulo': 'Cilindro 100 lb', 'precio': 285000.0, 'desc': 'Para alto consumo residencial'},
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeOrderId = ref.watch(activeOrderIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedir Gas GLP'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: Column(
        children: [
          // Banner de bienvenida con gradiente
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primary, AppTheme.primaryDark],
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('¡Hola! 👋',
                          style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 4),
                      const Text('¿Qué cilindro\nnecesitas?',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              height: 1.2)),
                    ],
                  ),
                ),
                Image.asset(
                  'assets/images/colgas_logo.png',
                  width: 60,
                  height: 60,
                  fit: BoxFit.contain,
                  color: Colors.white,
                  colorBlendMode: BlendMode.srcIn,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.propane_tank,
                    size: 48,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          // Aviso si hay pedido activo
          if (activeOrderId != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.warning, width: 1.5),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.warning.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.delivery_dining,
                            color: AppTheme.warning, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '¡Tienes un pedido activo!',
                              style: TextStyle(
                                color: AppTheme.warning,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tu gas va en camino',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.go('/cliente/estado'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.warning,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Ver mi pedido',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Lista de cilindros
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cilindros.length,
              itemBuilder: (context, i) {
                final c = _cilindros[i];
                return _CilindroCard(
                  tipo: c['tipo'] as String,
                  titulo: c['titulo'] as String,
                  precio: c['precio'] as double,
                  descripcion: c['desc'] as String,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CilindroCard extends StatelessWidget {
  final String tipo;
  final String titulo;
  final double precio;
  final String descripcion;

  const _CilindroCard({
    required this.tipo,
    required this.titulo,
    required this.precio,
    required this.descripcion,
  });

  String get _precioFormateado {
    final str = precio.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return '\$${buffer.toString()} COP';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shadowColor: AppTheme.primary.withValues(alpha: 0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          context.go('/cliente/confirmar', extra: {
            'tipo': tipo,
            'precio': precio,
            'titulo': titulo,
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Imagen cilindro — más grande
              Container(
                width: 90,
                height: 90,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  'assets/images/cilindro_$tipo.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _precioFormateado,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      descripcion,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              // Botón Pedir — color unificado azul
              ElevatedButton(
                onPressed: () {
                  context.go('/cliente/confirmar', extra: {
                    'tipo': tipo,
                    'precio': precio,
                    'titulo': titulo,
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  minimumSize: const Size(80, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Pedir',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
