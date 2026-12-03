class VisitRecord {
  final String id;
  final int landmarkId;
  final String landmarkTitle;
  final DateTime visitTime;
  final double? distance;
  final double userLat;
  final double userLon;
  final int? jobId;
  final String status; // 'pending', 'completed', 'queued', 'failed'

  const VisitRecord({
    required this.id,
    required this.landmarkId,
    required this.landmarkTitle,
    required this.visitTime,
    this.distance,
    required this.userLat,
    required this.userLon,
    this.jobId,
    required this.status,
  });

  factory VisitRecord.fromJson(Map<String, dynamic> json) {
    return VisitRecord(
      id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      landmarkId: json['landmark_id'] is int
          ? json['landmark_id'] as int
          : int.tryParse(json['landmark_id']?.toString() ?? '0') ?? 0,
      landmarkTitle: json['landmark_title']?.toString() ?? 'Landmark #${json['landmark_id']}',
      visitTime: json['visit_time'] != null
          ? DateTime.tryParse(json['visit_time'].toString()) ?? DateTime.now()
          : DateTime.now(),
      distance: json['distance'] != null
          ? (json['distance'] is num
              ? (json['distance'] as num).toDouble()
              : double.tryParse(json['distance'].toString()))
          : null,
      userLat: json['user_lat'] is num
          ? (json['user_lat'] as num).toDouble()
          : double.tryParse(json['user_lat']?.toString() ?? '0.0') ?? 0.0,
      userLon: json['user_lon'] is num
          ? (json['user_lon'] as num).toDouble()
          : double.tryParse(json['user_lon']?.toString() ?? '0.0') ?? 0.0,
      jobId: json['job_id'] is int
          ? json['job_id'] as int
          : int.tryParse(json['job_id']?.toString() ?? ''),
      status: json['status']?.toString() ?? 'pending',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'landmark_id': landmarkId,
      'landmark_title': landmarkTitle,
      'visit_time': visitTime.toIso8601String(),
      'distance': distance,
      'user_lat': userLat,
      'user_lon': userLon,
      'job_id': jobId,
      'status': status,
    };
  }

  VisitRecord copyWith({
    String? id,
    int? landmarkId,
    String? landmarkTitle,
    DateTime? visitTime,
    double? distance,
    double? userLat,
    double? userLon,
    int? jobId,
    String? status,
  }) {
    return VisitRecord(
      id: id ?? this.id,
      landmarkId: landmarkId ?? this.landmarkId,
      landmarkTitle: landmarkTitle ?? this.landmarkTitle,
      visitTime: visitTime ?? this.visitTime,
      distance: distance ?? this.distance,
      userLat: userLat ?? this.userLat,
      userLon: userLon ?? this.userLon,
      jobId: jobId ?? this.jobId,
      status: status ?? this.status,
    );
  }
}
