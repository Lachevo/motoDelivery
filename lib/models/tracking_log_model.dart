class TrackingLogModel {
  final String id;
  final String deliveryId;
  final String riderId;
  final double latitude;
  final double longitude;
  final DateTime recordedAt;

  const TrackingLogModel({
    required this.id,
    required this.deliveryId,
    required this.riderId,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
  });

  factory TrackingLogModel.fromMap(Map<String, dynamic> map) =>
      TrackingLogModel(
        id: map['id'] as String,
        deliveryId: map['delivery_id'] as String,
        riderId: map['rider_id'] as String,
        latitude: (map['latitude'] as num).toDouble(),
        longitude: (map['longitude'] as num).toDouble(),
        recordedAt: DateTime.parse(map['recorded_at'] as String),
      );
}
