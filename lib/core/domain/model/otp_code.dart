import 'package:family_directory/core/domain/exceptions/auth.exception.dart';

/// Code OTP à 6 chiffres (BRIEF §6.1).
class OtpCode {
  final String value;
  const OtpCode._(this.value);

  factory OtpCode.parse(String input) {
    final stripped = input.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(stripped)) {
      throw const InvalidOtpException();
    }
    return OtpCode._(stripped);
  }

  @override
  String toString() => value;
}
