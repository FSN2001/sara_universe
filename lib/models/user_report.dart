class UserReport {
  final String id;
  final String reporterId;
  final String reporterName;
  final String reportedUserId;
  final String reportedUserName;
  final String reportedUserRole;
  final String reason;
  final String status; // 'pending', 'resolved', 'dismissed'
  final DateTime createdAt;

  const UserReport({
    required this.id,
    required this.reporterId,
    required this.reporterName,
    required this.reportedUserId,
    required this.reportedUserName,
    required this.reportedUserRole,
    required this.reason,
    this.status = 'pending',
    required this.createdAt,
  });

  factory UserReport.fromJson(Map<String, dynamic> json) {
    return UserReport(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      reporterName: json['reporter_name'] as String? ?? 'Reporter',
      reportedUserId: (json['reported_user_id'] ?? json['reported_id'] ?? '') as String,
      reportedUserName: json['reported_user_name'] as String? ?? 'User',
      reportedUserRole: json['reported_user_role'] as String? ?? 'student',
      reason: json['reason'] as String,
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'reporter_name': reporterName,
      'reported_user_id': reportedUserId,
      'reported_user_name': reportedUserName,
      'reported_user_role': reportedUserRole,
      'reason': reason,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  UserReport copyWith({String? status}) {
    return UserReport(
      id: id,
      reporterId: reporterId,
      reporterName: reporterName,
      reportedUserId: reportedUserId,
      reportedUserName: reportedUserName,
      reportedUserRole: reportedUserRole,
      reason: reason,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
