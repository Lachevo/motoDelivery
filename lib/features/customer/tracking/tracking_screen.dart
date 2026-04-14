import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../models/delivery_model.dart';
import '../../../models/rider_model.dart';
import '../../../services/delivery_service.dart';
import '../../../services/tracking_service.dart';

final _deliveryStreamProvider =
    StreamProvider.family<DeliveryModel, String>((ref, id) {
  return ref.read(deliveryServiceProvider).streamDelivery(id);
});

final _riderStreamProvider =
    StreamProvider.family<RiderModel?, String>((ref, riderId) {
  return ref.read(trackingServiceProvider).streamRiderLocation(riderId);
});

class TrackingScreen extends ConsumerWidget {
  final String deliveryId;
  const TrackingScreen({super.key, required this.deliveryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveryAsync = ref.watch(_deliveryStreamProvider(deliveryId));

    return deliveryAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (delivery) => _TrackingView(delivery: delivery),
    );
  }
}

class _TrackingView extends ConsumerStatefulWidget {
  final DeliveryModel delivery;
  const _TrackingView({required this.delivery});

  @override
  ConsumerState<_TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends ConsumerState<_TrackingView> {
  GoogleMapController? _mapController;

  static const _statusLabels = {
    AppConstants.statusRequested: 'Finding rider…',
    AppConstants.statusAccepted: 'Rider accepted',
    AppConstants.statusEnRoutePickup: 'Rider on the way',
    AppConstants.statusPickedUp: 'Package picked up',
    AppConstants.statusEnRouteDelivery: 'Heading to you',
    AppConstants.statusDelivered: 'Delivered! 🎉',
    AppConstants.statusCancelled: 'Cancelled',
  };

  static const _statusOrder = [
    AppConstants.statusRequested,
    AppConstants.statusAccepted,
    AppConstants.statusEnRoutePickup,
    AppConstants.statusPickedUp,
    AppConstants.statusEnRouteDelivery,
    AppConstants.statusDelivered,
  ];

  @override
  Widget build(BuildContext context) {
    final delivery = widget.delivery;
    final riderId = delivery.riderId;

    RiderModel? rider;
    if (riderId != null) {
      final riderAsync = ref.watch(_riderStreamProvider(riderId));
      rider = riderAsync.valueOrNull;
    }

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('pickup'),
        position: LatLng(delivery.pickupLat, delivery.pickupLng),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ),
      Marker(
        markerId: const MarkerId('drop'),
        position: LatLng(delivery.dropLat, delivery.dropLng),
        icon:
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
      if (rider?.latitude != null)
        Marker(
          markerId: const MarkerId('rider'),
          position: LatLng(rider!.latitude!, rider.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: 'Your rider'),
        ),
    };

    if (rider?.latitude != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(LatLng(rider!.latitude!, rider.longitude!)),
      );
    }

    final isDelivered = delivery.status == AppConstants.statusDelivered;
    final isCancelled = delivery.status == AppConstants.statusCancelled;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Tracking'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/customer'),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(delivery.pickupLat, delivery.pickupLng),
                zoom: 14,
              ),
              markers: markers,
              mapType: MapType.normal,
              onMapCreated: (c) => _mapController = c,
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              color: AppTheme.surface,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status label
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDelivered
                              ? AppTheme.success
                              : isCancelled
                                  ? AppTheme.danger
                                  : AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _statusLabels[delivery.status] ??
                            delivery.status,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Progress steps
                  _StatusStepper(
                    current: delivery.status,
                    steps: _statusOrder,
                    labels: _statusLabels,
                  ),
                  const Spacer(),
                  // Cancel
                  if (!isDelivered && !isCancelled)
                    OutlinedButton(
                      onPressed: () async {
                        await ref
                            .read(deliveryServiceProvider)
                            .cancelDelivery(delivery.id);
                        if (context.mounted) context.go('/customer');
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.danger),
                        foregroundColor: AppTheme.danger,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Cancel Delivery'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusStepper extends StatelessWidget {
  final String current;
  final List<String> steps;
  final Map<String, String> labels;

  const _StatusStepper(
      {required this.current, required this.steps, required this.labels});

  @override
  Widget build(BuildContext context) {
    final currentIdx = steps.indexOf(current);
    return Row(
      children: List.generate(steps.length, (i) {
        final done = i <= currentIdx;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? AppTheme.primary : AppTheme.border,
                ),
              ),
              if (i < steps.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    color: done ? AppTheme.primary : AppTheme.border,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
