/// Sanitized public directory projection returned by get_public_directory RPC.
/// Excludes all private contacts and sensitive register numbers.
class DirectoryEntry {
  final String id;
  final String role;
  final String fullName;
  final String department;
  final String? avatarUrl;
  final String? bio;
  final DateTime? createdAt;

  const DirectoryEntry({
    required this.id,
    required this.role,
    required this.fullName,
    required this.department,
    this.avatarUrl,
    this.bio,
    this.createdAt,
  });

  bool get isAlumni => role == 'alumni';
  bool get isStudent => role == 'student';

  factory DirectoryEntry.fromJson(Map<String, dynamic> json) {
    return DirectoryEntry(
      id: json['id'] as String,
      role: json['role'] as String,
      fullName: json['full_name'] as String,
      department: json['department'] as String,
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
    );
  }
}
