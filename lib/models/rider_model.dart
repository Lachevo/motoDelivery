class RiderModel {
  final String id;
  final double? latitude;
  final double? longitude;
  final bool isOnline;
  final double rating;
  final DateTime updatedAt;

  const RiderModel({
    required this.id,
    this.latitude,
    this.longitude,
    required this.isOnline,
    required this.rating,
    required this.updatedAt,
  });

  factory RiderModel.fromMap(Map<String, dynamic> map) => RiderModel(
        id: map['id'] as String,
        latitude: (map['latitude'] as num?)?.toDouble(),
        longitude: (map['longitude'] as num?)?.toDouble(),
        isOnline: map['is_online'] as bool? ?? false,
        rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
        updatedAt: DateTime.parse(
            map['updated_at'] as String? ?? DateTime.now().toIso8601String()),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'latitude': latitude,
        'longitude': longitude,
        'is_online': isOnline,
        'rating': rating,
        'updated_at': updatedAt.toIso8601String(),
      };

  RiderModel copyWith({
    double? latitude,
    double? longitude,
    bool? isOnline,
    double? rating,
  }) =>
      RiderModel(
        id: id,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        isOnline: isOnline ?? this.isOnline,
        rating: rating ?? this.rating,
        updatedAt: DateTime.now(),
      );
}
