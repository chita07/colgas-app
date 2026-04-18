import 'package:geolocator/geolocator.dart';

class LocationResult {
  final double? lat;
  final double? lng;
  final String? error;

  const LocationResult({this.lat, this.lng, this.error});

  bool get hasLocation => lat != null && lng != null;
}

class LocationService {
  /// Intenta obtener la ubicación actual del dispositivo.
  /// Si el usuario niega el permiso o hay error, retorna sin ubicación.
  Future<LocationResult> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(error: 'GPS desactivado');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationResult(error: 'Permiso denegado');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(error: 'Permiso denegado permanentemente');
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      return LocationResult(lat: position.latitude, lng: position.longitude);
    } catch (e) {
      return LocationResult(error: e.toString());
    }
  }

  /// URL de Google Maps con las coordenadas del pedido
  static String googleMapsUrl(double lat, double lng) {
    return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
  }
}
