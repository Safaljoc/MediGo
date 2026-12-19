import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

Future<Position> currentPosition({required bool prompt}) async {
  if (!await Geolocator.isLocationServiceEnabled())
    throw Exception('Enable location services');
  var p = await Geolocator.checkPermission();
  if (prompt && p == LocationPermission.denied)
    p = await Geolocator.requestPermission();
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever)
    throw Exception(
      'Location permission required. You can enter coordinates manually.',
    );
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
}

Future<void> open(String uri) async {
  if (!await launchUrl(Uri.parse(uri), mode: LaunchMode.externalApplication))
    throw Exception('Could not open this action');
}
