class DeliveryModel {
  final String id;
  final String customerId;
  final String? riderId;
  final double pickupLat;
  final double pickupLng;
  final String pickupAddress;
  final double dropLat;
  final double dropLng;
  final String dropAddress;
  final String itemDescription;
  final String status;
  final double? price;
  final DateTime createdAt;
  final DateTime? completedAt;

  const DeliveryModel({
    required this.id,
    required this.customerId,
    this.riderId,
    required this.pickupLat,
    required this.pickupLng,
    required this.pickupAddress,
    required this.dropLat,
    required this.dropLng,
    required this.dropAddress,
    required this.itemDescription,
    required this.status,
    this.price,
    required this.createdAt,
    this.completedAt,
  });

  factory DeliveryModel.fromMap(Map<String, dynamic> map) => DeliveryModel(
        id: map['id'] as String,
        customerId: map['customer_id'] as String,
        riderId: map['rider_id'] as String?,
        pickupLat: (map['pickup_lat'] as num).toDouble(),
        pickupLng: (map['pickup_lng'] as num).toDouble(),
        pickupAddress: map['pickup_address'] as String,
        dropLat: (map['drop_lat'] as num).toDouble(),
        dropLng: (map['drop_lng'] as num).toDouble(),
        dropAddress: map['drop_address'] as String,
        itemDescription: map['item_description'] as String,
        status: map['status'] as String,
        price: (map['price'] as num?)?.toDouble(),
        createdAt: DateTime.parse(map['created_at'] as String),
        completedAt: map['completed_at'] != null
            ? DateTime.parse(map['completed_at'] as String)
            : null,
      );

  Map<String, dynamic> toMap() => {
        'customer_id': customerId,
        'rider_id': riderId,
        'pickup_lat': pickupLat,
        'pickup_lng': pickupLng,
        'pickup_address': pickupAddress,
        'drop_lat': dropLat,
        'drop_lng': dropLng,
        'drop_address': dropAddress,
        'item_description': itemDescription,
        'status': status,
        'price': price,
      };

  DeliveryModel copyWith({
    String? riderId,
    String? status,
    double? price,
    DateTime? completedAt,
  }) =>
      DeliveryModel(
        id: id,
        customerId: customerId,
        riderId: riderId ?? this.riderId,
        pickupLat: pickupLat,
        pickupLng: pickupLng,
        pickupAddress: pickupAddress,
        dropLat: dropLat,
        dropLng: dropLng,
        dropAddress: dropAddress,
        itemDescription: itemDescription,
        status: status ?? this.status,
        price: price ?? this.price,
        createdAt: createdAt,
        completedAt: completedAt ?? this.completedAt,
      );
}
