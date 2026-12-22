enum ConnectionStateStatus {
  none,
  pending,
  pendingSent,
  pendingReceived,
  accepted,
  rejected,
  cancelled,
}

class ConnectionRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final String senderName;
  final String senderRole;
  final String senderDepartment;
  final String? senderAvatar;
  final String receiverName;
  final String receiverRole;
  final String receiverDepartment;
  final String? receiverAvatar;
  final String message;
  final String status; // 'pending', 'accepted', 'rejected', 'cancelled'
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ConnectionRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.senderName,
    required this.senderRole,
    required this.senderDepartment,
    this.senderAvatar,
    required this.receiverName,
    required this.receiverRole,
    required this.receiverDepartment,
    this.receiverAvatar,
    required this.message,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';

  factory ConnectionRequest.fromJson(Map<String, dynamic> json) {
    return ConnectionRequest(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      receiverId: json['receiver_id'] as String,
      senderName: json['sender_name'] as String? ?? 'Sara Member',
      senderRole: json['sender_role'] as String? ?? 'student',
      senderDepartment: json['sender_department'] as String? ?? '',
      senderAvatar: json['sender_avatar'] as String?,
      receiverName: json['receiver_name'] as String? ?? 'Sara Member',
      receiverRole: json['receiver_role'] as String? ?? 'alumni',
      receiverDepartment: json['receiver_department'] as String? ?? '',
      receiverAvatar: json['receiver_avatar'] as String?,
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'sender_name': senderName,
      'sender_role': senderRole,
      'sender_department': senderDepartment,
      'sender_avatar': senderAvatar,
      'receiver_name': receiverName,
      'receiver_role': receiverRole,
      'receiver_department': receiverDepartment,
      'receiver_avatar': receiverAvatar,
      'message': message,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}
