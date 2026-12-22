class JobOpportunity {
  final String id;
  final String postedById;
  final String postedByName;
  final String title;
  final String company;
  final String location;
  final String type; // 'Full-time' or 'Internship'
  final String description;
  final List<String> skillsRequired;
  final String applicationUrl;
  final bool hasAlumniReferral;
  final String? deadline;
  final String workType; // 'Remote', 'On-site', 'Hybrid'
  final List<String> savedByUserIds;
  final List<String> appliedByUserIds;
  final DateTime postedAt;

  const JobOpportunity({
    required this.id,
    required this.postedById,
    required this.postedByName,
    required this.title,
    required this.company,
    required this.location,
    required this.type,
    required this.description,
    this.skillsRequired = const [],
    required this.applicationUrl,
    this.hasAlumniReferral = false,
    this.deadline,
    this.workType = 'Hybrid',
    this.savedByUserIds = const [],
    this.appliedByUserIds = const [],
    required this.postedAt,
  });

  bool get isInternship => type.toLowerCase() == 'internship';

  factory JobOpportunity.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : const [];

    return JobOpportunity(
      id: json['id'] as String,
      postedById: json['posted_by_id'] as String,
      postedByName: json['posted_by_name'] as String? ?? 'Alumni Mentor',
      title: json['title'] as String,
      company: json['company'] as String,
      location: json['location'] as String,
      type: json['type'] as String? ?? 'Full-time',
      description: json['description'] as String,
      skillsRequired: parseList(json['skills_required']),
      applicationUrl: json['application_url'] as String? ?? 'https://saralink.edu',
      hasAlumniReferral: json['has_alumni_referral'] as bool? ?? false,
      deadline: json['deadline'] as String?,
      workType: json['work_type'] as String? ?? 'Hybrid',
      savedByUserIds: parseList(json['saved_by_user_ids']),
      appliedByUserIds: parseList(json['applied_by_user_ids']),
      postedAt: json['posted_at'] != null
          ? DateTime.parse(json['posted_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'posted_by_id': postedById,
      'posted_by_name': postedByName,
      'title': title,
      'company': company,
      'location': location,
      'type': type,
      'description': description,
      'skills_required': skillsRequired,
      'application_url': applicationUrl,
      'has_alumni_referral': hasAlumniReferral,
      'deadline': deadline,
      'work_type': workType,
      'saved_by_user_ids': savedByUserIds,
      'applied_by_user_ids': appliedByUserIds,
      'posted_at': postedAt.toIso8601String(),
    };
  }

  JobOpportunity copyWith({
    String? title,
    String? company,
    String? location,
    String? type,
    String? description,
    List<String>? skillsRequired,
    String? applicationUrl,
    bool? hasAlumniReferral,
    String? deadline,
    String? workType,
    List<String>? savedByUserIds,
    List<String>? appliedByUserIds,
  }) {
    return JobOpportunity(
      id: id,
      postedById: postedById,
      postedByName: postedByName,
      title: title ?? this.title,
      company: company ?? this.company,
      location: location ?? this.location,
      type: type ?? this.type,
      description: description ?? this.description,
      skillsRequired: skillsRequired ?? this.skillsRequired,
      applicationUrl: applicationUrl ?? this.applicationUrl,
      hasAlumniReferral: hasAlumniReferral ?? this.hasAlumniReferral,
      deadline: deadline ?? this.deadline,
      workType: workType ?? this.workType,
      savedByUserIds: savedByUserIds ?? this.savedByUserIds,
      appliedByUserIds: appliedByUserIds ?? this.appliedByUserIds,
      postedAt: postedAt,
    );
  }
}
