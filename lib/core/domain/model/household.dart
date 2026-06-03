/// Un foyer = une adresse partagée. Les champs sensibles peuvent être null
/// (filtrage serveur pour le tier B : ville/région seulement).
class Household {
  final String id;
  final String? label;
  final String? addressLine1;
  final String? addressLine2;
  final String? postalCode;
  final String city;
  final String? region;
  final String country;
  final double? latitude;
  final double? longitude;

  const Household({
    required this.id,
    required this.city,
    required this.country,
    this.label,
    this.addressLine1,
    this.addressLine2,
    this.postalCode,
    this.region,
    this.latitude,
    this.longitude,
  });

  bool get hasExactAddress => addressLine1 != null;
  bool get hasCoordinates => latitude != null && longitude != null;

  String get oneLineAddress {
    final parts = <String>[
      ?addressLine1,
      if (postalCode != null) '$postalCode $city' else city,
      country,
    ];
    return parts.join(', ');
  }

  factory Household.fromJson(Map<String, dynamic> json) => Household(
    id: json['id'] as String,
    label: json['label'] as String?,
    addressLine1: json['address_line1'] as String?,
    addressLine2: json['address_line2'] as String?,
    postalCode: json['postal_code'] as String?,
    city: json['city'] as String,
    region: json['region'] as String?,
    country: json['country'] as String,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'address_line1': addressLine1,
    'address_line2': addressLine2,
    'postal_code': postalCode,
    'city': city,
    'region': region,
    'country': country,
    'latitude': latitude,
    'longitude': longitude,
  };
}
