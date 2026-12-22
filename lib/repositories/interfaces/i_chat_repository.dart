import '../../models/chat_conversation.dart';
import '../../models/chat_message.dart';

abstract class IChatRepository {
  Future<List<ChatConversation>> getConversations();
  Future<List<ChatMessage>> getMessages(String conversationId);
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String receiverId,
    required String content,
  });
  Future<void> markAsRead(String conversationId);
  Future<void> clearConversation(String conversationId);
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<void> reportUser(String userId, String reason);
  Future<bool> isUserBlocked(String userId);
}
