import '../../models/user_profile.dart';

abstract class ISearchRepository {
  Future<List<UserProfile>> searchProfiles({
    String? query,
    String? role,
    String? department,
    int? graduationYear,
    String? company,
    String? jobTitle,
    String? skill,
  });
}
