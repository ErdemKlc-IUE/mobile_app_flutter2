import 'dart:io';

import 'package:geolocator/geolocator.dart';

import 'device_capabilities.dart';

class LocationService {
  /// Konum izni kontrolü ve isteme
  static Future<bool> ensurePermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    if (permission == LocationPermission.deniedForever) return false;

    return true;
  }

  /// Mevcut konumu al (tek seferlik)
  static Future<Position?> getCurrentPosition() async {
    if (!await ensurePermission()) return null;
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  /// Konum akışı için bekleme süresi; dolunca son bilinen konuma bakılır.
  static const fixTimeout = Duration(seconds: 20);

  /// Son bilinen konumun kullanılabileceği en fazla yaş
  static const lastKnownMaxAge = Duration(minutes: 2);

  /// Konum akışı ayarları. Google Play Hizmetleri olmayan Android cihazda
  /// doğrudan cihazın kendi konum yöneticisi (GPS/ağ) kullanılır.
  static LocationSettings streamSettings() {
    if (Platform.isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        forceLocationManager: DeviceCapabilities.current.gms == false,
      );
    }
    return const LocationSettings(
        accuracy: LocationAccuracy.high, distanceFilter: 10);
  }

  /// Bir konum yedek olarak kullanılabilir mi: sahte değil ve yeterince yeni.
  static bool isUsableFallback(Position p, {DateTime? now}) {
    if (p.isMocked) return false;
    final age = (now ?? DateTime.now()).difference(p.timestamp);
    return !age.isNegative && age <= lastKnownMaxAge;
  }

  /// Canlı konum süresinde gelmezse denenir: en fazla 2 dakikalık son konum.
  static Future<Position?> lastKnownFresh() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return (p != null && isUsableFallback(p)) ? p : null;
    } catch (_) {
      return null;
    }
  }

  /// Sahte konum kontrolü
  static bool isMockLocation(Position position) {
    return position.isMocked;
  }
}
