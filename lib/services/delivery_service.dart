import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/supabase_client.dart';
import '../models/delivery_model.dart';

final deliveryServiceProvider =
    Provider<DeliveryService>((ref) => DeliveryService());

class DeliveryService {
  /// Create a new delivery request
  Future<DeliveryModel> createDelivery({
    required String customerId,
    required double pickupLat,
    required double pickupLng,
    required String pickupAddress,
    required double dropLat,
    required double dropLng,
    required String dropAddress,
    required String itemDescription,
    double? price,
  }) async {
    final data = await supabase
        .from('deliveries')
        .insert({
          'customer_id': customerId,
          'pickup_lat': pickupLat,
          'pickup_lng': pickupLng,
          'pickup_address': pickupAddress,
          'drop_lat': dropLat,
          'drop_lng': dropLng,
          'drop_address': dropAddress,
          'item_description': itemDescription,
          'status': AppConstants.statusRequested,
          'price': price,
        })
        .select()
        .single();
    return DeliveryModel.fromMap(data);
  }

  /// Fetch single delivery
  Future<DeliveryModel?> fetchDelivery(String deliveryId) async {
    final data = await supabase
        .from('deliveries')
        .select()
        .eq('id', deliveryId)
        .maybeSingle();
    return data != null ? DeliveryModel.fromMap(data) : null;
  }

  /// Customer: list past deliveries
  Future<List<DeliveryModel>> fetchCustomerHistory(String customerId) async {
    final data = await supabase
        .from('deliveries')
        .select()
        .eq('customer_id', customerId)
        .order('created_at', ascending: false);
    return (data as List).map((e) => DeliveryModel.fromMap(e)).toList();
  }

  /// Rider: list their deliveries
  Future<List<DeliveryModel>> fetchRiderHistory(String riderId) async {
    final data = await supabase
        .from('deliveries')
        .select()
        .eq('rider_id', riderId)
        .order('created_at', ascending: false);
    return (data as List).map((e) => DeliveryModel.fromMap(e)).toList();
  }

  /// Update delivery status
  Future<void> updateStatus(String deliveryId, String status) async {
    final updates = <String, dynamic>{'status': status};
    if (status == AppConstants.statusDelivered) {
      updates['completed_at'] = DateTime.now().toIso8601String();
    }
    await supabase.from('deliveries').update(updates).eq('id', deliveryId);
  }

  /// Rider accepts delivery
  Future<void> acceptDelivery(String deliveryId, String riderId) async {
    await supabase.from('deliveries').update({
      'rider_id': riderId,
      'status': AppConstants.statusAccepted,
    }).eq('id', deliveryId);
  }

  /// Cancel delivery
  Future<void> cancelDelivery(String deliveryId) async {
    await supabase.from('deliveries').update({
      'status': AppConstants.statusCancelled,
    }).eq('id', deliveryId);
  }

  /// Real-time stream of a single delivery row (for tracking screen)
  Stream<DeliveryModel> streamDelivery(String deliveryId) {
    return supabase
        .from('deliveries')
        .stream(primaryKey: ['id'])
        .eq('id', deliveryId)
        .map((rows) => DeliveryModel.fromMap(rows.first));
  }

  /// Real-time stream of pending (requested) deliveries — for rider incoming requests
  Stream<List<DeliveryModel>> streamPendingDeliveries() {
    return supabase
        .from('deliveries')
        .stream(primaryKey: ['id'])
        .eq('status', AppConstants.statusRequested)
        .order('created_at')
        .map((rows) => rows.map((e) => DeliveryModel.fromMap(e)).toList());
  }
}
