class Landmark {
  final int id;
  final String title;
  final double lat;
  final double lon;
  final String image;
  final bool isActive;
  final int visitCount;
  final double avgDistance;
  final double score;

  const Landmark({
    required this.id,
    required this.title,
    required this.lat,
    required this.lon,
    required this.image,
    this.isActive = true,
    this.visitCount = 0,
    this.avgDistance = 0.0,
    this.score = 50.0,
  });

  factory Landmark.fromJson(Map<String, dynamic> json) {
    final rawActive = json['is_active'];
    bool active = true;
    if (rawActive != null) {
      if (rawActive is bool) {
        active = rawActive;
      } else if (rawActive is num) {
        active = rawActive == 1;
      } else {
        active = rawActive.toString() == '1' || rawActive.toString().toLowerCase() == 'true';
      }
    }

    final rawScore = json['score'] is num
        ? (json['score'] as num).toDouble()
        : double.tryParse(json['score']?.toString() ?? '') ?? 50.0;

    // Sanitize score: default 0.0 or out-of-range scores to baseline 50.0 (Medium / Orange)
    final sanitizedScore = (rawScore <= 0.0 || rawScore > 100.0) ? 50.0 : rawScore;

    return Landmark(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? 'Untitled Landmark',
      lat: json['lat'] is num
          ? (json['lat'] as num).toDouble()
          : double.tryParse(json['lat']?.toString() ?? '0.0') ?? 0.0,
      lon: json['lon'] is num
          ? (json['lon'] as num).toDouble()
          : double.tryParse(json['lon']?.toString() ?? '0.0') ?? 0.0,
      image: json['image']?.toString() ?? '',
      isActive: active,
      visitCount: json['visit_count'] is int
          ? json['visit_count'] as int
          : int.tryParse(json['visit_count']?.toString() ?? '0') ?? 0,
      avgDistance: json['avg_distance'] is num
          ? (json['avg_distance'] as num).toDouble()
          : double.tryParse(json['avg_distance']?.toString() ?? '0.0') ?? 0.0,
      score: sanitizedScore,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'lat': lat,
      'lon': lon,
      'image': image,
      'is_active': isActive ? 1 : 0,
      'visit_count': visitCount,
      'avg_distance': avgDistance,
      'score': score,
    };
  }

  String get fullImageUrl {
    if (image.isEmpty) {
      return 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=80';
    }
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return image;
    }
    final cleanPath = image.startsWith('/') ? image.substring(1) : image;
    return 'https://labs.anontech.info/cse489/exm3/$cleanPath';
  }

  Landmark copyWith({
    int? id,
    String? title,
    double? lat,
    double? lon,
    String? image,
    bool? isActive,
    int? visitCount,
    double? avgDistance,
    double? score,
  }) {
    return Landmark(
      id: id ?? this.id,
      title: title ?? this.title,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      image: image ?? this.image,
      isActive: isActive ?? this.isActive,
      visitCount: visitCount ?? this.visitCount,
      avgDistance: avgDistance ?? this.avgDistance,
      score: score ?? this.score,
    );
  }
}
