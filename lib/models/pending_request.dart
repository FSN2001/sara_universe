class PendingRequest {
  final String id;
  final String registerNo;
  final String submittedName;
  final String role;
  final String status;
  final String? adminNotes;
  final DateTime? createdAt;

  const PendingRequest({
    required this.id,
    required this.registerNo,
    required this.submittedName,
    required this.role,
    required this.status,
    this.adminNotes,
    this.createdAt,
  });

  factory PendingRequest.fromJson(Map<String, dynamic> json) {
    return PendingRequest(
      id: json['id'] as String,
      registerNo: json['register_no'] as String,
      submittedName: json['submitted_name'] as String,
      role: json['role'] as String,
      status: json['status'] as String,
      adminNotes: json['admin_notes'] as String?,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'register_no': registerNo,
      'submitted_name': submittedName,
      'role': role,
      'status': status,
      'admin_notes': adminNotes,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
