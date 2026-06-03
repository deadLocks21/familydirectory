/// Appareil connecté d'une personne (BRIEF §7.1). Son identifiant est stable et
/// persistant ; il est envoyé via l'en-tête `X-Device-Id`.
class Device {
  final String id;
  final String? name;
  const Device({required this.id, this.name});

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Device && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
