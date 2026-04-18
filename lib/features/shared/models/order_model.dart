import 'dart:convert';

class Order {
  final String id;
  final String tipoCilindro; // '33', '40', '100'
  final double precio;
  final String celular;
  final double? lat;
  final double? lng;
  String estado; // 'pendiente' | 'en_camino' | 'entregado'
  final String nombreCliente;
  final DateTime timestamp;
  final String? medioPago; // 'efectivo' | 'nequi'

  Order({
    required this.id,
    required this.tipoCilindro,
    required this.precio,
    required this.celular,
    this.lat,
    this.lng,
    required this.estado,
    required this.nombreCliente,
    required this.timestamp,
    this.medioPago,
  });

  /// Peso del cilindro en libras
  int get pesoLibras => int.parse(tipoCilindro);

  /// Precio formateado en pesos colombianos
  String get precioFormateado {
    final num = precio.toInt();
    final str = num.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return '\$${buffer.toString()} COP';
  }

  /// Tiene coordenadas GPS
  bool get tieneUbicacion => lat != null && lng != null;

  /// Etiqueta de estado legible
  String get estadoLabel {
    switch (estado) {
      case 'pendiente':
        return 'Pendiente';
      case 'en_camino':
        return 'En camino';
      case 'entregado':
        return 'Entregado';
      default:
        return estado;
    }
  }

  /// Etiqueta del medio de pago
  String get medioPagoLabel {
    switch (medioPago) {
      case 'efectivo':
        return '💵 Efectivo';
      case 'nequi':
        return '📱 Nequi';
      default:
        return '—';
    }
  }

  Order copyWith({String? estado, String? medioPago}) {
    return Order(
      id: id,
      tipoCilindro: tipoCilindro,
      precio: precio,
      celular: celular,
      lat: lat,
      lng: lng,
      estado: estado ?? this.estado,
      nombreCliente: nombreCliente,
      timestamp: timestamp,
      medioPago: medioPago ?? this.medioPago,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipoCilindro': tipoCilindro,
        'precio': precio,
        'celular': celular,
        'lat': lat,
        'lng': lng,
        'estado': estado,
        'nombreCliente': nombreCliente,
        'timestamp': timestamp.toIso8601String(),
        'medioPago': medioPago,
      };

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'],
        tipoCilindro: json['tipoCilindro'],
        precio: (json['precio'] as num).toDouble(),
        celular: json['celular'],
        lat: json['lat'] != null ? (json['lat'] as num).toDouble() : null,
        lng: json['lng'] != null ? (json['lng'] as num).toDouble() : null,
        estado: json['estado'],
        nombreCliente: json['nombreCliente'],
        timestamp: DateTime.parse(json['timestamp']),
        medioPago: json['medioPago'] as String?,
      );

  static String encode(List<Order> orders) =>
      jsonEncode(orders.map((o) => o.toJson()).toList());

  static List<Order> decode(String orders) =>
      (jsonDecode(orders) as List<dynamic>)
          .map((e) => Order.fromJson(e as Map<String, dynamic>))
          .toList();
}
