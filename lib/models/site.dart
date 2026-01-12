class Site {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final int radiusM;
  final bool isActive;
  final DateTime createdAt;

  Site({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusM,
    required this.isActive,
    required this.createdAt,
  });

  factory Site.fromJson(Map<String, dynamic> json) {
    return Site(
      id: json['id'] as String,
      name: json['name'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      radiusM: json['radius_m'] as int,
      isActive: json['is_active'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lat': lat,
      'lng': lng,
      'radius_m': radiusM,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

