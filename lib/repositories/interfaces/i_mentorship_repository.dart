import '../../models/mentorship_request.dart';
import '../../models/user_profile.dart';

abstract class IMentorshipRepository {
  Future<List<UserProfile>> getAvailableMentors();
  Future<MentorshipRequest> requestMentorship({
    required String alumniId,
    required String topic,
    required String note,
  });
  Future<List<MentorshipRequest>> getMyMentorshipRequests();
  Future<void> updateRequestStatus(String requestId, String newStatus);
}
