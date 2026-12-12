/// What a password-reset step returned: whether it worked, the message the
/// server wrote, and the reset token the code unlocks.
class ApiActionResult {
  const ApiActionResult({
    required this.ok,
    this.message,
    this.token,
    this.fieldErrors = const <String, List<String>>{},
  });

  final bool ok;

  /// The first message the server sent, usually Arabic.
  final String? message;

  /// The reset token [ApiAuthService.verifyPasswordResetOtp] received.
  final String? token;

  /// Field name to messages, when the server rejected the values.
  final Map<String, List<String>> fieldErrors;
}
