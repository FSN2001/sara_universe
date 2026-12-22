import '../../models/connection_request.dart';
import '../../models/user_profile.dart';

abstract class IConnectionRepository {
  Future<ConnectionStateStatus> getConnectionStatus(String peerId);
  Future<ConnectionRequest> sendConnectionRequest({
    required String receiverId,
    String? message,
  });
  Future<void> acceptRequest(String requestId);
  Future<void> rejectRequest(String requestId);
  Future<void> cancelRequest(String requestId);
  Future<List<ConnectionRequest>> getReceivedPendingRequests();
  Future<List<ConnectionRequest>> getSentPendingRequests();
  Future<List<UserProfile>> getAcceptedConnections();
}
