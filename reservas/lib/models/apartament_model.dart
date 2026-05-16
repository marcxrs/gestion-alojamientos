class Apartament {
  final String id;
  final String ownerId;
  final String name;
  final String? description;
  final String? shortDescription;
  final double pricePerNight;
  final int maxGuests;
  final int bedrooms;
  final int bathrooms;
  final List<String> amenities;
  final List<String> images;
  final double? latitude;
  final double? longitude;

  Apartament({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description,
    this.shortDescription,
    required this.pricePerNight,
    required this.maxGuests,
    required this.bedrooms,
    required this.bathrooms,
    required this.amenities,
    required this.images,
    this.latitude,
    this.longitude,
  });

  factory Apartament.fromJson(Map<String, dynamic> json) {
    return Apartament(
      id: json['id'],
      ownerId: json['owner_id'],
      name: json['name'],
      description: json['description'],
      shortDescription: json['short_description'],
      pricePerNight: (json['price_per_night'] as num).toDouble(),
      maxGuests: json['max_guests'],
      bedrooms: json['bedrooms'],
      bathrooms: json['bathrooms'],
      amenities: List<String>.from(json['amenities'] ?? []),
      images: List<String>.from(json['images'] ?? []),
      latitude: json['latitude'] as double?,
      longitude: json['longitude'] as double?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'owner_id': ownerId,
      'description': description,
      'short_description': shortDescription,
      'price_per_night': pricePerNight,
      'max_guests': maxGuests,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'amenities': amenities,
      'images': images,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}