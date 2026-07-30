// Énumérations partagées du domaine (PUR Dart). Les valeurs `wire` correspondent
// exactement aux chaînes échangées avec l'API (cf. api/API.md).

enum Gender {
  female,
  male,
  other,
  unknown;

  String get wire => name;

  static Gender fromWire(String? value) => Gender.values.firstWhere(
    (g) => g.name == value,
    orElse: () => Gender.unknown,
  );
}

enum Role {
  member,
  admin,
  superAdmin;

  String get wire => switch (this) {
    Role.member => 'member',
    Role.admin => 'admin',
    Role.superAdmin => 'super_admin',
  };

  static Role fromWire(String? value) => switch (value) {
    'admin' => Role.admin,
    'super_admin' => Role.superAdmin,
    _ => Role.member,
  };
}

/// Catégorie de lien → pilote la couleur de la pastille (BRIEF §11.4).
enum LinkCategory {
  self,
  parent,
  child,
  sibling,
  spouse,
  extended;

  static LinkCategory fromWire(String? value) => LinkCategory.values.firstWhere(
    (c) => c.name == value,
    orElse: () => LinkCategory.extended,
  );
}

/// Tier de visibilité (BRIEF §8.4) : A = cercle proche, B = famille étendue.
enum VisibilityTier {
  closeCircle, // A
  extended; // B

  static VisibilityTier fromWire(String? value) =>
      value == 'B' ? VisibilityTier.extended : VisibilityTier.closeCircle;
}

enum UnionStatus {
  married,
  civilUnion,
  partners,
  separated,
  divorced,
  widowed;

  String get wire => switch (this) {
    UnionStatus.married => 'married',
    UnionStatus.civilUnion => 'civil_union',
    UnionStatus.partners => 'partners',
    UnionStatus.separated => 'separated',
    UnionStatus.divorced => 'divorced',
    UnionStatus.widowed => 'widowed',
  };

  String get label => switch (this) {
    UnionStatus.married => 'Marié·e',
    UnionStatus.civilUnion => 'Pacsé·e',
    UnionStatus.partners => 'En couple',
    UnionStatus.separated => 'Séparé·e',
    UnionStatus.divorced => 'Divorcé·e',
    UnionStatus.widowed => 'Veuf/veuve',
  };

  static UnionStatus fromWire(String? value) => switch (value) {
    'married' => UnionStatus.married,
    'civil_union' => UnionStatus.civilUnion,
    'separated' => UnionStatus.separated,
    'divorced' => UnionStatus.divorced,
    'widowed' => UnionStatus.widowed,
    _ => UnionStatus.partners,
  };
}

/// Nature d'une filiation. Le modèle la porte depuis toujours ; elle se saisit
/// à la pose du lien et se corrige après coup (une adoption reconnue plus tard,
/// une belle-filiation mal renseignée).
enum ParentKind {
  biological,
  adoptive,
  step;

  String get wire => name;

  String get label => switch (this) {
    ParentKind.biological => 'Biologique',
    ParentKind.adoptive => 'Adoptive',
    ParentKind.step => 'Belle-filiation',
  };

  static ParentKind fromWire(String? value) => ParentKind.values.firstWhere(
    (k) => k.name == value,
    orElse: () => ParentKind.biological,
  );
}

/// Type de lien direct posable à la création (BRIEF §6.2).
enum LinkType {
  parent,
  child,
  spouse;

  String get wire => name;

  String get label => switch (this) {
    LinkType.parent => 'Parent',
    LinkType.child => 'Enfant',
    LinkType.spouse => 'Conjoint·e',
  };
}

/// Mode du super admin (BRIEF §8.4) : `normal` = expérience bornée, `superView` = tout.
enum AdminMode {
  normal,
  superView;

  String? get queryParam => this == AdminMode.superView ? 'super' : null;
}
