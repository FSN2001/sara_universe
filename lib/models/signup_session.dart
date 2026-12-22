/// In-memory staged signup session data received from verify-signup RPC.
/// Tokens are kept strictly in ephemeral memory and discarded upon completion.
class SignupSession {
  final String role;
  final String registerNo;
  final String submittedName;
  final String sessionToken;
  final String maskedEmail;
  final String? maskedMobile;
  final String department;

  const SignupSession({
    required this.role,
    required this.registerNo,
    required this.submittedName,
    required this.sessionToken,
    required this.maskedEmail,
    this.maskedMobile,
    required this.department,
  });

  factory SignupSession.fromJson({
    required String role,
    required String registerNo,
    required String submittedName,
    required Map<String, dynamic> json,
  }) {
    return SignupSession(
      role: role,
      registerNo: registerNo,
      submittedName: submittedName,
      sessionToken: json['session_token'] as String,
      maskedEmail: json['masked_email'] as String? ?? '',
      maskedMobile: json['masked_mobile'] as String?,
      department: json['department'] as String? ?? '',
    );
  }
}
