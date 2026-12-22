class ProjectItem {
  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerRole;
  final String title;
  final String description;
  final List<String> techStack;
  final List<String> teamMembers;
  final String? projectUrl;
  final List<String> interestedUserIds;
  final DateTime createdAt;

  final String category;
  final int teamSize;
  final String status;
  final List<String> joinRequests;

  const ProjectItem({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerRole,
    required this.title,
    required this.description,
    this.techStack = const [],
    this.teamMembers = const [],
    this.projectUrl,
    this.interestedUserIds = const [],
    this.category = 'General',
    this.teamSize = 4,
    this.status = 'open',
    this.joinRequests = const [],
    required this.createdAt,
  });

  factory ProjectItem.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : const [];

    return ProjectItem(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      ownerName: json['owner_name'] as String? ?? 'Sara Member',
      ownerRole: json['owner_role'] as String? ?? 'student',
      title: json['title'] as String,
      description: json['description'] as String,
      techStack: parseList(json['tech_stack']),
      teamMembers: parseList(json['team_members']),
      projectUrl: json['project_url'] as String?,
      interestedUserIds: parseList(json['interested_user_ids']),
      category: json['category'] as String? ?? 'General',
      teamSize: (json['team_size'] as num?)?.toInt() ?? 4,
      status: json['status'] as String? ?? 'open',
      joinRequests: parseList(json['join_requests']),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'owner_id': ownerId,
      'owner_name': ownerName,
      'owner_role': ownerRole,
      'title': title,
      'description': description,
      'tech_stack': techStack,
      'team_members': teamMembers,
      'project_url': projectUrl,
      'interested_user_ids': interestedUserIds,
      'category': category,
      'team_size': teamSize,
      'status': status,
      'join_requests': joinRequests,
      'created_at': createdAt.toIso8601String(),
    };
  }

  ProjectItem copyWith({
    String? title,
    String? description,
    List<String>? techStack,
    List<String>? teamMembers,
    String? projectUrl,
    List<String>? interestedUserIds,
    String? category,
    int? teamSize,
    String? status,
    List<String>? joinRequests,
  }) {
    return ProjectItem(
      id: id,
      ownerId: ownerId,
      ownerName: ownerName,
      ownerRole: ownerRole,
      title: title ?? this.title,
      description: description ?? this.description,
      techStack: techStack ?? this.techStack,
      teamMembers: teamMembers ?? this.teamMembers,
      projectUrl: projectUrl ?? this.projectUrl,
      interestedUserIds: interestedUserIds ?? this.interestedUserIds,
      category: category ?? this.category,
      teamSize: teamSize ?? this.teamSize,
      status: status ?? this.status,
      joinRequests: joinRequests ?? this.joinRequests,
      createdAt: createdAt,
    );
  }
}
