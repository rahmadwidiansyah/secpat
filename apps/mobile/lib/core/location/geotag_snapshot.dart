import 'dart:ui' show Offset;

import 'package:geolocator/geolocator.dart';

import 'reverse_geocoder.dart';
import 'static_map_tile.dart';

/// Geotag siap tempel: koordinat, akurasi, dan alamat (bila tersedia).
class GeotagSnapshot {
  const GeotagSnapshot({
    this.latitude,
    this.longitude,
    this.accuracyM,
    this.address,
    this.mapTile,
    this.mapPin,
  });

  final double? latitude;
  final double? longitude;
  final double? accuracyM;
  final String? address;
  final List<int>? mapTile;
  final Offset? mapPin;
}

/// Best-effort geotag untuk jalur foto selain layar checkpoint.
///
/// Memakai last-known fix lebih dulu agar tidak menahan shutter, lalu alamat
/// dari cache lokal. Kegagalan apa pun menghasilkan snapshot kosong.
Future<GeotagSnapshot> captureGeotag() async {
  try {
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }
    if (position == null) return const GeotagSnapshot();

    final address = await ReverseGeocoder()
        .addressFor(position.latitude, position.longitude);
    final mapTile = await StaticMapTile()
        .bytesFor(position.latitude, position.longitude);

    return GeotagSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyM: position.accuracy,
      address: address,
      mapTile: mapTile,
      mapPin: StaticMapTile.pinFraction(
        position.latitude,
        position.longitude,
      ),
    );
  } catch (_) {
    return const GeotagSnapshot();
  }
}
