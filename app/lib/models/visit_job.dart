class VisitJob {
  final int jobId;
  final String status;
  final double? distance;
  final String? error;

  const VisitJob({
    required this.jobId,
    required this.status,
    this.distance,
    this.error,
  });

  bool get isDone => status.toLowerCase() == 'done';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isFailed => status.toLowerCase() == 'failed';

  factory VisitJob.fromJson(Map<String, dynamic> json) {
    return VisitJob(
      jobId: json['job_id'] is int
          ? json['job_id'] as int
          : int.tryParse(json['job_id']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'unknown',
      distance: json['distance'] != null
          ? (json['distance'] is num
              ? (json['distance'] as num).toDouble()
              : double.tryParse(json['distance'].toString()))
          : null,
      error: json['error']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'job_id': jobId,
      'status': status,
      if (distance != null) 'distance': distance,
      if (error != null) 'error': error,
    };
  }
}
