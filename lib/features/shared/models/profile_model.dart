
class Profile {
  final String id;
  final String nombre;
  final String telefono;
  final String? direccionPredeterminada;
  final double? lat;
  final double? lng;
  final String rol;
  final DateTime createdAt;

  Profile({
    required this.id,
    required this.nombre,
    required this.telefono,
    this.direccionPredeterminada,
    this.lat,
    this.lng,
    required this.rol,
    required this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      nombre: json['nombre'] ?? '',
      telefono: json['telefono'] ?? '',
      direccionPredeterminada: json['direccion_predeterminada'],
      lat: json['lat'] != null ? double.tryParse(json['lat'].toString()) : null,
      lng: json['lng'] != null ? double.tryParse(json['lng'].toString()) : null,
      rol: json['rol'] ?? 'cliente',
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'telefono': telefono,
      'direccion_predeterminada': direccionPredeterminada,
      'lat': lat,
      'lng': lng,
      'rol': rol,
    };
  }

  bool get isAdmin => rol == 'admin';
}
