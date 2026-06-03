import 'package:family_directory/core/domain/exceptions/auth.exception.dart';

/// Numéro de téléphone international (E.164) — identité de connexion (BRIEF §7.3).
class PhoneNumber {
  final String e164;
  const PhoneNumber._(this.e164);

  factory PhoneNumber.parse(String input) {
    final stripped = input.replaceAll(RegExp(r'[\s.\-()]'), '');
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
