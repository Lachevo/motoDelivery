import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../models/delivery_model.dart';
import '../../../services/delivery_service.dart';

final _deliveryNavProvider =
    FutureProvider.family<DeliveryModel?, String>((ref, id) {
  return ref.read(deliveryServiceProvider).fetchDelivery(id);
});

class RiderNavigationScreen extends ConsumerWidget {
  final String deliveryId;
  const RiderNavigationScreen({super.key, required this.deliveryId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveryAsync = ref.watch(_deliveryNavProvider(deliveryId));

    return deliveryAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (delivery) {
        if (delivery == null) {
          return const Scaffold(
              body: Center(child: Text('Delivery not found')));
        }
        return _NavView(delivery: delivery);
      },
    );
  }
}

class _NavView extends ConsumerStatefulWidget {
  final DeliveryModel delivery;
  const _NavView({required this.delivery});

  @override
  ConsumerState<_NavView> createState() => _NavViewState();
}

class _NavViewState extends ConsumerState<_NavView> {

  @override
  Widget build(BuildContext context) {
    final d = widget.delivery;
    final isEnRoutePickup = d.status == AppConstants.statusAccepted ||
        d.status == AppConstants.statusEnRoutePickup;

    final targetLat = isEnRoutePickup ? d.pickupLat : d.dropLat;
    final targetLng = isEnRoutePickup ? d.pickupLng : d.dropLng;
    final targetAddress =
        isEnRoutePickup ? d.pickupAddress : d.dropAddress;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEnRoutePickup
            ? 'En Route to Pickup'
            : 'En Route to Drop-off'),
        leading: const SizedBox.shrink(),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(targetLat, targetLng),
                zoom: 15,
              ),
              markers: {
                Marker(
                  markerId: const MarkerId('target'),
                  position: LatLng(targetLat, targetLng),
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                      isEnRoutePickup
                          ? BitmapDescriptor.hueOrange
                          : BitmapDescriptor.hueAzure),
                  infoWindow: InfoWindow(
                      title:
                          isEnRoutePickup ? 'Pickup here' : 'Deliver here'),
                ),
              },
              myLocationEnabled: true,
              mapType: MapType.normal,
            ),
          ),
          Container(
            color: AppTheme.surface,
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isEnRoutePickup
                          ? Icons.circle
                          : Icons.location_on,
                      color: isEnRoutePickup
                          ? AppTheme.primary
                          : const Color(0xFF3B82F6),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(targetAddress,
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Item: ${d.itemDescription}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    if (isEnRoutePickup) {
                      context.go('/rider/proof/${d.id}/pickup');
                    } else {
                      context.go('/rider/proof/${d.id}/delivery');
                    }
                  },
                  child: Text(isEnRoutePickup
                      ? "I've Arrived — Take Pickup Photo"
                      : "I've Arrived — Take Delivery Photo"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
