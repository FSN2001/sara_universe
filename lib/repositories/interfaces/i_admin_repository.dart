import '../../models/dummy_account.dart';
import '../../models/pending_request.dart';
import '../../models/user_report.dart';

abstract class IAdminRepository {
  Future<Map<String, dynamic>> getPlatformStatistics();
  Future<List<DummyAccount>> getAllUsers({String? role, String? query});
  Future<void> toggleUserStatus(String userId, bool isActive);
  Future<List<UserReport>> getReportedUsers();
  Future<void> resolveReport(String reportId, String action);
  Future<List<PendingRequest>> getPendingRequests();
  Future<Map<String, dynamic>> approvePendingSignup({
    required String requestId,
    String? adminNotes,
  });
  Future<void> removeModeratedProject(String projectId);
  Future<void> removeModeratedJob(String jobId);
}
