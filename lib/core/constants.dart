/// App-wide constants
class AppConstants {
  AppConstants._();

  // Addis Ababa city centre lat/lng
  static const double addisLat = 9.0300;
  static const double addisLng = 38.7400;

  // Location update interval (seconds)
  static const int locationUpdateInterval = 4;

  // Rider request timeout
  static const int riderRequestTimeoutSeconds = 30;

  // Supabase storage bucket
  static const String proofsBucket = 'proofs';

  // Delivery status enum values (must match DB)
  static const String statusRequested = 'requested';
  static const String statusAccepted = 'accepted';
  static const String statusEnRoutePickup = 'en_route_pickup';
  static const String statusPickedUp = 'picked_up';
  static const String statusEnRouteDelivery = 'en_route_delivery';
  static const String statusDelivered = 'delivered';
  static const String statusCancelled = 'cancelled';
}
