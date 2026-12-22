class MentorshipRequest {
  final String id;
  final String studentId;
  final String studentName;
  final String studentDepartment;
  final String alumniId;
  final String alumniName;
  final String topic;
  final String note;
  final String status; // 'pending', 'accepted', 'rejected', 'completed'
  final DateTime createdAt;

  const MentorshipRequest({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentDepartment,
    required this.alumniId,
    required this.alumniName,
    required this.topic,
    required this.note,
    required this.status,
    required this.createdAt,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';

  factory MentorshipRequest.fromJson(Map<String, dynamic> json) {
    return MentorshipRequest(
      id: json['id'] as String,
      studentId: json['student_id'] as String,
      studentName: json['student_name'] as String? ?? 'Student',
      studentDepartment: json['student_department'] as String? ?? '',
      alumniId: json['alumni_id'] as String,
      alumniName: json['alumni_name'] as String? ?? 'Alumni Mentor',
      topic: json['topic'] as String,
      note: json['note'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'student_id': studentId,
      'student_name': studentName,
      'student_department': studentDepartment,
      'alumni_id': alumniId,
      'alumni_name': alumniName,
      'topic': topic,
      'note': note,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
