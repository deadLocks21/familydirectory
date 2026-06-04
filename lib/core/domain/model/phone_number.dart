import 'package:family_directory/core/domain/exceptions/auth.exception.dart';

/// Numéro de téléphone international (E.164) — identité de connexion (BRIEF §7.3).
class PhoneNumber {
  final String e164;
  const PhoneNumber._(this.e164);

  factory PhoneNumber.parse(String input) {
    var stripped = input.replaceAll(RegExp(r'[\s.\-()]'), '');
    // Format national français (0X XX XX XX XX) → E.164 (+33…).
    if (RegExp(r'^0[1-9]\d{8}$').hasMatch(stripped)) {
      stripped = '+33${stripped.substring(1)}';
    }
    if (!RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(stripped)) {
      throw InvalidPhoneNumberException(input);
    }
    return PhoneNumber._(stripped);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PhoneNumber && other.e164 == e164);

  @override
  int get hashCode => e164.hashCode;

  @override
  String toString() => e164;
}
