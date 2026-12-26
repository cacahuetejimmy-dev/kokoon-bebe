import 'package:geolocator/geolocator.dart';

/// La position n'a pas pu être lue ; [message] dit quoi faire.
class LocateException implements Exception {
  const LocateException(this.message);
  final String message;
}

/// Position approximative du téléphone (latitude, longitude). Demande
/// l'autorisation seulement si [ask] : jamais sans un geste du parent.
Future<(double, double)> locatePhone({required bool ask}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocateException(
      'La localisation du téléphone est coupée. Allumez-la, ou tapez '
      'votre ville.',
    );
  }
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied && ask) {
    p = await Geolocator.requestPermission();
  }
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
    throw const LocateException(
      'Localisation refusée. Autorisez-la dans les réglages du téléphone, '
      'ou tapez votre ville.',
    );
  }
  final at = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.low,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return (at.latitude, at.longitude);
}
