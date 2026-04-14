import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../core/constants.dart';
import '../core/supabase_client.dart';
import '../models/rider_model.dart';

final trackingServiceProvider =
    Provider<TrackingService>((ref) => TrackingService());

class TrackingService {
  Timer? _locationTimer;

  /// Start broadcasting rider location every N seconds
  Future<void> startBroadcasting(String riderId) async {
    await _ensurePermission();
    _locationTimer?.cancel();

    _locationTimer = Timer.periodic(
      const Duration(seconds: AppConstants.locationUpdateInterval),
      (_) async {
        final pos = await Geolocator.getCurrentPosition();
        await supabase.from('riders').update({
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', riderId);
      },
    );
  }

  void stopBroadcasting() {
    _locationTimer?.cancel();
    _locationTimer = null;
  }

  /// Toggle online status
  Future<void> setOnlineStatus(String riderId, {required bool online}) async {
    await supabase.from('riders').update({
      'is_online': online,
    }).eq('id', riderId);
  }

  /// Fetch rider current location (for customer tracking)
  Stream<RiderModel?> streamRiderLocation(String riderId) {
    return supabase
        .from('riders')
        .stream(primaryKey: ['id'])
        .eq('id', riderId)
        .map((rows) => rows.isEmpty ? null : RiderModel.fromMap(rows.first));
  }

  Future<void> _ensurePermission() async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) {
      throw Exception('Location permission denied permanently.');
    }
  }
}
