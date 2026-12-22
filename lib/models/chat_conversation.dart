class ChatConversation {
  final String id;
  final String peerId;
  final String peerName;
  final String peerRole;
  final String peerDepartment;
  final String? peerAvatar;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;

  const ChatConversation({
    required this.id,
    required this.peerId,
    required this.peerName,
    required this.peerRole,
    required this.peerDepartment,
    this.peerAvatar,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['id'] as String,
      peerId: json['peer_id'] as String,
      peerName: json['peer_name'] as String? ?? 'Sara Member',
      peerRole: json['peer_role'] as String? ?? 'student',
      peerDepartment: json['peer_department'] as String? ?? '',
      peerAvatar: json['peer_avatar'] as String?,
      lastMessage: json['last_message'] as String?,
      lastMessageTime: json['last_message_time'] != null
          ? DateTime.parse(json['last_message_time'] as String)
          : null,
      unreadCount: json['unread_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'peer_id': peerId,
      'peer_name': peerName,
      'peer_role': peerRole,
      'peer_department': peerDepartment,
      'peer_avatar': peerAvatar,
      'last_message': lastMessage,
      'last_message_time': lastMessageTime?.toIso8601String(),
      'unread_count': unreadCount,
    };
  }
}
