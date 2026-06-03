import 'package:family_directory/core/domain/model/device.dart';
import 'package:family_directory/core/domain/model/self_person.dart';

/// Session authentifiée : JWT + device + fiche de la personne connectée.
class Session {
  final String jwt;
  final Device device;
  final SelfPerson person;

  const Session({required this.jwt, required this.device, required this.person});

  Session copyWith({SelfPerson? person}) =>
      Session(jwt: jwt, device: device, person: person ?? this.person);
}
