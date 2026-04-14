import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../services/delivery_service.dart';

class CustomerHomeScreen extends ConsumerStatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  ConsumerState<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends ConsumerState<CustomerHomeScreen> {
  GoogleMapController? _mapController;
  LatLng? _pickupLatLng;
  LatLng? _dropLatLng;
  final _pickupController = TextEditingController();
  final _dropController = TextEditingController();
  final _itemController = TextEditingController();
  bool _requesting = false;
  bool _showForm = false;

  static const _addisCenter = LatLng(AppConstants.addisLat, AppConstants.addisLng);

  @override
  void initState() {
    super.initState();
    _locateUser();
  }

  Future<void> _locateUser() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      final ll = LatLng(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() => _pickupLatLng = ll);
        _pickupController.text =
            '${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
        _mapController?.animateCamera(CameraUpdate.newLatLng(ll));
      }
    } catch (_) {}
  }

  Future<void> _requestDelivery() async {
    if (_pickupLatLng == null || _dropLatLng == null) {
      _showSnack('Please set both pickup and drop-off locations on the map.');
      return;
    }
    if (_itemController.text.trim().isEmpty) {
      _showSnack('Please describe the item to deliver.');
      return;
    }
    setState(() => _requesting = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      final delivery = await ref.read(deliveryServiceProvider).createDelivery(
            customerId: userId,
            pickupLat: _pickupLatLng!.latitude,
            pickupLng: _pickupLatLng!.longitude,
            pickupAddress: _pickupController.text,
            dropLat: _dropLatLng!.latitude,
            dropLng: _dropLatLng!.longitude,
            dropAddress: _dropController.text,
            itemDescription: _itemController.text.trim(),
            price: _estimatePrice(),
          );
      if (mounted) {
        context.go('/customer/tracking/${delivery.id}');
      }
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  double _estimatePrice() {
    if (_pickupLatLng == null || _dropLatLng == null) return 0;
    final distanceKm = Geolocator.distanceBetween(
          _pickupLatLng!.latitude,
          _pickupLatLng!.longitude,
          _dropLatLng!.latitude,
          _dropLatLng!.longitude,
        ) /
        1000;
    // Base 50 ETB + 15 ETB/km
    return (50 + distanceKm * 15).roundToDouble();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>{
      if (_pickupLatLng != null)
        Marker(
          markerId: const MarkerId('pickup'),
          position: _pickupLatLng!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueOrange),
          infoWindow: const InfoWindow(title: 'Pickup'),
        ),
      if (_dropLatLng != null)
        Marker(
          markerId: const MarkerId('drop'),
          position: _dropLatLng!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'Drop-off'),
        ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Motodelivery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            onPressed: () => context.go('/customer/history'),
            tooltip: 'History',
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _pickupLatLng ?? _addisCenter,
              zoom: 14,
            ),
            markers: markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            mapType: MapType.normal,
            onMapCreated: (c) => _mapController = c,
            onTap: (ll) {
              if (!_showForm) return;
              setState(() {
                if (_pickupLatLng == null) {
                  _pickupLatLng = ll;
                  _pickupController.text =
                      '${ll.latitude.toStringAsFixed(4)}, ${ll.longitude.toStringAsFixed(4)}';
                } else {
                  _dropLatLng = ll;
                  _dropController.text =
                      '${ll.latitude.toStringAsFixed(4)}, ${ll.longitude.toStringAsFixed(4)}';
                }
              });
            },
          ),

          // Request form panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: _showForm ? _buildForm() : _buildPrompt(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _locateUser,
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.my_location, color: Colors.white),
      ),
    );
  }

  Widget _buildPrompt() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Where do you need delivery?',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: () => setState(() => _showForm = true),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Request a Delivery'),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('New Delivery',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
            IconButton(
              icon: const Icon(Icons.close, color: AppTheme.textSecondary),
              onPressed: () => setState(() => _showForm = false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Tap map to set pickup, then drop-off',
            style:
                TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        const SizedBox(height: 12),
        TextField(
          controller: _pickupController,
          readOnly: true,
          style: const TextStyle(color: AppTheme.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Pickup location',
            prefixIcon:
                Icon(Icons.circle, color: AppTheme.primary, size: 14),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _dropController,
          readOnly: true,
          style: const TextStyle(color: AppTheme.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Drop-off location',
            prefixIcon:
                Icon(Icons.location_on, color: Color(0xFF3B82F6), size: 18),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _itemController,
          style: const TextStyle(color: AppTheme.textPrimary),
          decoration: const InputDecoration(
            labelText: 'What to deliver? (documents, package…)',
            prefixIcon: Icon(Icons.inventory_2_outlined,
                color: AppTheme.textSecondary),
          ),
        ),
        if (_dropLatLng != null) ...[
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Estimated price',
                    style: TextStyle(color: AppTheme.textSecondary)),
                Text(
                  'ETB ${_estimatePrice().toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 16),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _requesting ? null : _requestDelivery,
          child: _requesting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : const Text('Confirm Delivery'),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
