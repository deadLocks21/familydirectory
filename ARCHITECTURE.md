# Ma Tribu — Architecture de l'application Flutter

> **Statut** : architecture cible (v1) · **Repo** : `app/` (dépôt Flutter indépendant)
> **Objet** : décrire l'architecture *du code* de l'app mobile — couches, dépendances, conventions, et la place de chaque brique (auth, navigation, hors-ligne, carte, thème).
> **Sources** : la spec produit [`../BRIEF.md`](../BRIEF.md) (§9.3 notamment) + trois apps de référence dont on reprend les patterns éprouvés :
> - **`songbook-app`** → l'architecture hexagonale de référence (couches pures, règle *Provider → Service → Repository*, DTO, intercepteurs Dio, jumeaux `InMemory*`, bootstrap).
> - **`motorz/app`** → navigation **go_router** pilotée par une machine à états de session, **connectivité** + bannière hors-ligne, `AppColors` `ThemeExtension`.
> - **`kidflix`** → flux **auth OTP/SMS**, **`SessionController`** (sealed state), stockage du **device**, intercepteur `Authorization` + `X-Device-Id`.

---

## Sommaire

1. [Principes directeurs](#1-principes-directeurs)
2. [Les quatre couches](#2-les-quatre-couches)
3. [Arborescence cible de `lib/`](#3-arborescence-cible-de-lib)
4. [Couche Domain](#4-couche-domain)
5. [Couche Application](#5-couche-application)
6. [Couche Infrastructure](#6-couche-infrastructure)
7. [Couche UI](#7-couche-ui)
8. [Authentification & session](#8-authentification--session)
9. [Navigation (go_router)](#9-navigation-go_router)
10. [Hors-ligne : lecture en cache, écriture en ligne](#10-hors-ligne--lecture-en-cache-écriture-en-ligne)
11. [Vue égocentrée & données partagées](#11-vue-égocentrée--données-partagées)
12. [Carte Mapbox](#12-carte-mapbox)
13. [Thème & design system](#13-thème--design-system)
14. [Bootstrap (`main.dart`)](#14-bootstrap-maindart)
15. [Conventions de code](#15-conventions-de-code)
16. [Dépendances (`pubspec.yaml`)](#16-dépendances-pubspecyaml)
17. [Tests](#17-tests)
18. [Ce qu'on reprend / ce qu'on adapte](#18-ce-quon-reprend--ce-quon-adapte)
19. [Ordre de mise en place](#19-ordre-de-mise-en-place)

---

## 1. Principes directeurs

- **Architecture hexagonale** (ports & adapters). Quatre couches, dépendances **unidirectionnelles** :
  `UI → Application → Domain ← Infrastructure`. Le **Domain** ne dépend de personne.
- **Domain & Application purs** : zéro `import` de Flutter, Dio, Riverpod, drift. Testables sans framework, sans appareil.
- **Règle d'or : Provider → Service → Repository.** L'UI ne touche **jamais** un repository, ne manipule **jamais** une entité Domain — uniquement des **DTO** exposés par des providers Riverpod qui passent par des **services**.
- **Riverpod = seule couche infrastructure.** Toute la DI et tout l'état vivent dans `infrastructure/**/providers/` (+ quelques providers d'état d'écran dans `ui/`). Codegen `@riverpod` partout.
- **Lecture hors-ligne, écriture en ligne.** L'app démarre et se consulte depuis un **cache drift** ; **toute écriture exige le réseau** (sinon action désactivée + **bannière « Hors connexion »**). Pas de file de synchronisation conflictuelle (cf. §10).
- **JSON écrit à la main.** Pas de `freezed`/`json_serializable`. `build_runner` est **réservé à Riverpod** (et drift). Les `fromJson`/`toJson` sont du Dart explicite et lisible.
- **Un jumeau `InMemory*` par port.** Chaque interface Domain a une impl concrète (`dio.*`/`drift.*`/`shared_preferences.*`) **et** une impl mémoire (tests + mode démo/web). Le mode démo s'obtient à la compilation (pas d'`API_BASE_URL`) **ou à l'exécution**, en saisissant le numéro de démonstration — c'est le compte des relecteurs des stores (§6.5).
- **Imports absolus** : `package:family_directory/...`, jamais de `../`.
- **La parenté est calculée côté serveur.** L'app ne contient **aucun** moteur de parenté : elle reçoit le libellé du lien (« Cousin germain ») et le *tier* de visibilité dans les DTO de la vue égocentrée (§11).

---

## 2. Les quatre couches

```
        ┌─────────────────────────────────────────────────────────────┐
        │                            UI                                │
        │  pages/ · router/ · theme/ · widgets/      (Flutter + Riverpod)│
        │  ne voit que des DTO, via des providers                       │
        └───────────────┬─────────────────────────────────────────────┘
                        │ ref.watch(...) → providers
        ┌───────────────▼─────────────────────────────────────────────┐
        │                       Application                            │
        │  services/ (orchestration) · usecases/ · dtos/   (Dart pur)  │
        │  mappe Domain → DTO, applique la logique applicative          │
        └───────────────┬─────────────────────────────────────────────┘
                        │ dépend des interfaces (ports)
        ┌───────────────▼─────────────────────────────────────────────┐
        │                         Domain                               │
        │  model/ (entités, value objects) · services/ (ports)         │
        │  exceptions/                                  (Dart pur, 0 dép)│
        └───────────────▲─────────────────────────────────────────────┘
                        │ implémente les ports
        ┌───────────────┴─────────────────────────────────────────────┐
        │                     Infrastructure                           │
        │  api/ · auth/ · http/ · cache/ · connectivity/ · map/        │
        │  providers/ (@riverpod = DI)     (Dio · drift · shared_prefs)│
        └─────────────────────────────────────────────────────────────┘
```

| Couche | Dossier | Dépend de | Flutter | Riverpod | HTTP/DB |
|---|---|---|:---:|:---:|:---:|
| **Domain** | `lib/core/domain/` | — (rien) | ❌ | ❌ | ❌ |
| **Application** | `lib/core/application/` | Domain | ❌ | ❌ | ❌ |
| **Infrastructure** | `lib/infrastructure/` | Domain | ❌ | ✅ | ✅ |
| **UI** | `lib/ui/` | Application (+ DTO) | ✅ | ✅ | ❌ |

> **Pourquoi cette rigueur ?** Elle rend les règles métier (parenté côté serveur mise à part : visibilité d'écran, bornes de saisie côté client, états de session) testables en isolation, et permet de basculer une impl (Dio ↔ InMemory, drift ↔ mémoire) sans toucher à l'UI. C'est exactement le découpage de `songbook-app`/`motorz`/`kidflix`.

---

## 3. Arborescence cible de `lib/`

```
app/lib/
├── main.dart                        # bootstrap : ProviderContainer manuel, error handlers, restore session, runApp
│
├── core/
│   ├── domain/                      # PUR Dart — aucune dépendance externe
│   │   ├── model/
│   │   │   ├── person.dart          # entité centrale (vivant/défunt, avec/sans compte)
│   │   │   ├── household.dart       # foyer = adresse + habitants
│   │   │   ├── parent_child.dart    # lien de filiation (atomique)
│   │   │   ├── family_union.dart    # lien de couple (atomique)
│   │   │   ├── kinship.dart         # libellé de lien + catégorie + tier (calculés serveur)
│   │   │   ├── visibility_tier.dart # enum : closeCircle / extended  (tier A / B)
│   │   │   ├── role.dart            # enum : member / admin / superAdmin
│   │   │   ├── session.dart         # JWT + device + person courante
│   │   │   ├── device.dart          # id (uuid) + nom
│   │   │   ├── phone_number.dart    # value object E.164 validé
│   │   │   ├── otp_code.dart        # value object 6 chiffres validé
│   │   │   └── uuid_value.dart      # value object id
│   │   ├── services/                # PORTS (interfaces abstraites) — le contrat
│   │   │   ├── auth.repository.dart
│   │   │   ├── session_store.dart            # persistance JWT + device (SharedPreferences)
│   │   │   ├── persons.repository.dart        # vue égocentrée (annuaire/carte/arbre)
│   │   │   ├── persons_cache.repository.dart  # cache local lecture (drift)
│   │   │   ├── households.repository.dart
│   │   │   ├── links.repository.dart          # POST/DELETE parent_child + union
│   │   │   ├── calendar.repository.dart        # URL webcal .ics
│   │   │   ├── connectivity.service.dart       # online/offline
│   │   │   ├── geocode.service.dart            # (option) géocodage côté client
│   │   │   ├── device_identity.service.dart    # lit/crée le device id
│   │   │   └── logger.service.dart
│   │   └── exceptions/
│   │       ├── auth.exception.dart   # UnknownPhoneNumber, InvalidOtp, OtpExpired…
│   │       └── api.exception.dart    # enveloppe { error: { code } } typée
│   │
│   └── application/                 # PUR Dart — dépend de Domain seulement
│       ├── dtos/                    # ce que voit l'UI (jamais d'entité Domain)
│       │   ├── person.dto.dart      # porte le libellé de lien + tier + droits (canEdit…)
│       │   ├── household.dto.dart
│       │   ├── map_marker.dto.dart  # 1 marqueur = 1 foyer (n habitants)
│       │   ├── tree_node.dto.dart   # inclut les défunts (✝)
│       │   ├── birthday.dto.dart
│       │   └── session_state.dart   # MACHINE À ÉTATS scellée (cf. §8)
│       ├── services/                # orchestration applicative (1 par feature)
│       │   ├── auth.service.dart
│       │   ├── directory.service.dart   # annuaire/carte/arbre depuis la vue égocentrée
│       │   ├── person_edit.service.dart # création/édition (bornes de rôle côté client)
│       │   ├── household.service.dart
│       │   ├── calendar.service.dart
│       │   └── admin_mode.service.dart  # bascule super_admin (mode normal/super)
│       └── usecases/                # détails privés des services (non exposés à l'UI)
│           ├── request_otp.usecase.dart
│           ├── verify_otp.usecase.dart
│           ├── claim_profile.usecase.dart
│           └── restore_session.usecase.dart
│
├── infrastructure/                 # SEUL endroit avec Riverpod ; impls concrètes
│   ├── api/                         # clients Dio écrits à la main
│   │   ├── dio.persons.repository.dart
│   │   ├── in_memory.persons.repository.dart
│   │   ├── dio.households.repository.dart
│   │   ├── dio.links.repository.dart
│   │   ├── dio.calendar.repository.dart
│   │   └── providers/               # @riverpod : repository_provider + service_provider
│   ├── auth/
│   │   ├── dio.auth.repository.dart
│   │   ├── in_memory.auth.repository.dart
│   │   ├── shared_preferences.session_store.dart # SharedPreferences
│   │   ├── in_memory.session_store.dart
│   │   └── providers/
│   │       ├── dio.provider.dart               # client Dio + intercepteurs
│   │       ├── session.controller_provider.dart # SessionController (machine à états)
│   │       ├── current_session.provider.dart
│   │       └── impersonation.providers.dart   # observation en cours (§8.5)
│   ├── http/
│   │   ├── auth.interceptor.dart    # Bearer JWT + X-Device-Id
│   │   ├── impersonation.interceptor.dart # bloque les écritures en observation
│   │   └── version.interceptor.dart # X-App-Version
│   ├── cache/                       # drift — graphe familial en lecture hors-ligne
│   │   ├── drift/app_database.dart
│   │   ├── drift.persons_cache.repository.dart
│   │   └── providers/
│   ├── connectivity/
│   │   ├── connectivity_plus.service.dart
│   │   └── providers/
│   ├── map/                         # adaptateur Mapbox
│   │   ├── mapbox.geocode.service.dart
│   │   └── providers/
│   ├── device/
│   │   └── shared_preferences.device_identity.service.dart
│   ├── logger/
│   └── providers/                   # providers transverses : apiBaseUrl, demoMode…
│
└── ui/
    ├── pages/
    │   ├── auth/                     # phone_entry.page · otp.page · claim.page
    │   ├── shell/                    # SegmentedShell (Annuaire / Carte / Arbre)
    │   ├── directory/                # annuaire (liste + recherche + pastilles)
    │   ├── map/                      # carte Mapbox (foyers par tier)
    │   ├── tree/                     # arbre ego-centré (seul écran avec les défunts)
    │   ├── person_detail/
    │   ├── person_edit/              # bottom sheet ajout/édition + bloc Foyer
    │   ├── birthdays/                # écran dédié + abonnement .ics
    │   └── settings/                 # profil + bascule mode admin/super-admin
    ├── router/
    │   └── app_router.dart           # go_router + redirect piloté par SessionState
    ├── theme/
    │   └── app_colors.dart           # ✅ déjà en place (TribuPalette + AppColors + AppThemeData)
    └── widgets/                      # composants signature : member_card, offline_banner, link_pill…
```

> **Variante d'organisation des providers.** `songbook-app` place les providers **par feature** (`infrastructure/<feature>/providers/`), `motorz` les centralise (`infrastructure/providers/`). On suit `songbook` (par feature) pour la lisibilité, en gardant un `infrastructure/providers/` pour le **transverse** (Dio, connectivité, `apiBaseUrl`, `demoMode`, session).

---

## 4. Couche Domain

**Rôle** : le vocabulaire métier et les contrats. Des données et des interfaces, rien d'autre.

### 4.1 Entités & value objects (`model/`)

Classes immuables, `const` quand possible, `==`/`hashCode` à la main, **invariants validés au constructeur**. Aucun `import` Flutter/Dio.

```dart
// lib/core/domain/model/person.dart
import 'package:family_directory/core/domain/model/role.dart';
import 'package:family_directory/core/domain/model/uuid_value.dart';

/// Le nœud central : un individu (vivant ou défunt, avec ou sans compte).
/// Fusionne « individu » et « compte » (cf. BRIEF §7.1).
class Person {
  final UuidValue id;
  final String firstName;
  final String lastName;
  final String? maidenName;
  final Gender gender;            // sert aux libellés de parenté
  final DateTime? birthDate;
  final DateTime? deathDate;      // non nul ⇒ défunt (visible seulement dans l'arbre)
  final Role role;
  final DateTime? claimedAt;      // 1re connexion ⇒ fiche réclamée
  final UuidValue? householdId;   // null = pas d'adresse propre

  const Person({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.role,
    this.maidenName,
    this.birthDate,
    this.deathDate,
    this.claimedAt,
    this.householdId,
  });

  bool get isDeceased => deathDate != null;
  bool get isClaimed => claimedAt != null;
}
```

Les **value objects** portent leur validation (réutilisés tels quels de `kidflix`) :

```dart
// lib/core/domain/model/phone_number.dart — identité de connexion (E.164 international)
class PhoneNumber {
  final String e164;                 // +33612345678
  const PhoneNumber._(this.e164);

  factory PhoneNumber.parse(String input) {
    final stripped = input.replaceAll(RegExp(r'[\s.\-()]'), '');
    // Validation internationale (E.164) ; le formatage fin est délégué à un package téléphone.
    if (!RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(stripped)) {
      throw InvalidPhoneNumberException(input);
    }
    return PhoneNumber._(stripped);
  }
}

// lib/core/domain/model/otp_code.dart — code à 6 chiffres
class OtpCode {
  final String value;
  const OtpCode._(this.value);
  factory OtpCode.parse(String input) {
    if (!RegExp(r'^\d{6}$').hasMatch(input)) throw const InvalidOtpException();
    return OtpCode._(input);
  }
}
```

### 4.2 Ports (`services/`)

Des `abstract interface class`. C'est le **contrat** que l'infrastructure implémente. Aucun détail technique ne fuit (pas de `Response`, pas de `Map` brute exposée).

```dart
// lib/core/domain/services/auth.repository.dart
abstract interface class AuthRepository {
  Future<OtpChallenge> requestOtp(PhoneNumber phone);       // → expiresAt + délai de renvoi
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device);
  Future<void> logout(Device device);                       // supprime le device côté serveur
}

// lib/core/domain/services/persons.repository.dart — la VUE ÉGOCENTRÉE filtrée (§11)
abstract interface class PersonsRepository {
  Future<EgocentricView> fetchView({AdminMode? mode});      // annuaire/carte/arbre en un appel
  Future<void> createPerson(NewPerson draft);
  Future<void> updatePerson(UuidValue id, PersonPatch patch);
}

// lib/core/domain/services/session_store.dart — persistance sécurisée
abstract interface class SessionStore {
  Future<Session?> read();
  Future<void> write(Session session);
  Future<void> clear();                 // logout : efface JWT (garde le device id)
  Future<Device> readOrCreateDevice();  // device id stable, généré une fois
}
```

### 4.3 Exceptions (`exceptions/`)

Des types métier (jamais de `DioException` qui remonte vers l'UI). L'infra **traduit** les erreurs HTTP en exceptions Domain.

```dart
// lib/core/domain/exceptions/auth.exception.dart
sealed class AuthException implements Exception {
  const AuthException();
}
class UnknownPhoneNumberException extends AuthException { /* 404 : pas d'inscription libre */ }
class InvalidOtpException extends AuthException {}          // 401
class OtpExpiredException extends AuthException {}          // 410
class RateLimitedException extends AuthException {}         // 429
```

---

## 5. Couche Application

**Rôle** : orchestrer le Domain et **mapper vers des DTO**. Toujours pur Dart (au plus `dart:async`, `dart:convert`).

### 5.1 La règle Provider → Service → Repository

L'UI appelle un **provider**, qui expose un **service**, qui appelle un ou plusieurs **repositories** (interfaces Domain). Les **usecases** sont des détails *privés* du service — jamais exposés directement.

```dart
// lib/core/application/services/directory.service.dart
import 'package:family_directory/core/application/dtos/person.dto.dart';
import 'package:family_directory/core/domain/services/persons.repository.dart';

/// Sert l'annuaire, la carte et l'arbre depuis UNE vue égocentrée filtrée.
class DirectoryService {
  final PersonsRepository _persons;
  const DirectoryService(this._persons);

  Future<List<PersonDto>> directory({AdminMode? mode}) async {
    final view = await _persons.fetchView(mode: mode);
    final people = view.persons.where((p) => !p.isDeceased).toList()
      ..sort((a, b) => a.lastName.compareTo(b.lastName));
    return people.map((p) => PersonDto.fromView(p, view)).toList(); // libellé + tier embarqués
  }

  Future<List<MapMarkerDto>> mapMarkers({AdminMode? mode}) async { /* 1 marqueur / foyer visible */ }
  Future<List<TreeNodeDto>> tree({AdminMode? mode}) async { /* inclut les défunts */ }
}
```

Un service peut composer des usecases privés (modèle `songbook` `SyncService`) :

```dart
// lib/core/application/services/auth.service.dart
class AuthService {
  final RequestOtpUseCase requestOtp;
  final VerifyOtpUseCase verifyOtp;
  final RestoreSessionUseCase restoreSession;

  AuthService(AuthRepository auth, SessionStore store)
      : requestOtp = RequestOtpUseCase(auth),
        verifyOtp = VerifyOtpUseCase(auth, store),
        restoreSession = RestoreSessionUseCase(store);
}
```

### 5.2 Les DTO : la frontière Application ↔ UI

L'UI ne voit **jamais** `Person` (entité Domain). Elle reçoit `PersonDto` : des types simples (`String` au lieu de `UuidValue`), **enrichis de ce que l'écran a besoin d'afficher** — le libellé du lien, le tier, et les **droits** pré-calculés (`canEdit`).

```dart
// lib/core/application/dtos/person.dto.dart
class PersonDto {
  final String id;
  final String fullName;
  final String? city;            // tier B : ville seule
  final String? exactAddress;    // tier A uniquement (null sinon — filtré serveur ET ici)
  final String? phoneNumber;     // tier A uniquement
  final String relationLabel;    // « Mère », « Cousin germain »… (calculé serveur)
  final LinkCategory category;   // parent / sibling / extended… → couleur de pastille
  final bool isDeceased;
  final bool canEdit;            // droit dérivé du rôle + propriété (claimed) côté serveur

  const PersonDto({ /* … */ });

  factory PersonDto.fromView(Person p, EgocentricView view) { /* mapping + lookup tier/label */ }

  Map<String, dynamic> toJson() => { /* écrit à la main */ };
  factory PersonDto.fromJson(Map<String, dynamic> j) => PersonDto( /* écrit à la main */ );
}
```

> **Point clé Ma Tribu** : `relationLabel`, `category` et le masquage (`exactAddress`/`phoneNumber` à `null` au-delà du tier A) viennent **du serveur** (vue égocentrée filtrée). L'app ne recalcule rien — elle se contente d'afficher. C'est la différence majeure avec un moteur de parenté embarqué.

---

## 6. Couche Infrastructure

**Rôle** : implémenter les ports, câbler la DI Riverpod, parler à Dio / drift / SharedPreferences / Mapbox. **Seule** couche autorisée à importer Riverpod, Flutter (services), HTTP et DB.

### 6.1 Client Dio + intercepteurs

Un **seul** `Dio` partagé, fourni par un provider, avec deux intercepteurs (modèle `songbook`/`motorz`/`kidflix`).

```dart
// lib/infrastructure/http/auth.interceptor.dart
class AuthInterceptor extends Interceptor {
  final Session? Function() _session;        // lecture paresseuse → survit aux login/logout
  AuthInterceptor(this._session);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.path.startsWith('/auth/')) return handler.next(options); // routes publiques
    final session = _session();
    if (session != null) {
      options.headers['Authorization'] = 'Bearer ${session.jwt}';
      options.headers['X-Device-Id'] = session.device.id;               // requireAuth côté API
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final code = (err.response?.data is Map) ? err.response!.data['error']?['code'] : null;
    if (err.response?.statusCode == 401 && code == 'invalid_token') {
      // device supprimé / JWT révoqué → on signale un retour à l'écran d'auth
      // (cf. SessionController.onUnauthorized — modèle songbook sessionRevocationProvider)
    }
    handler.next(err);
  }
}
```

```dart
// lib/infrastructure/auth/providers/dio.provider.dart
@riverpod
Dio dio(Ref ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
    contentType: 'application/json',
  ));
  dio.interceptors.add(VersionInterceptor());                 // X-App-Version
  dio.interceptors.add(AuthInterceptor(() => ref.read(currentSessionProvider)));
  return dio;
}
```

### 6.2 Impl HTTP d'un port (écrite à la main)

L'impl traduit l'erreur HTTP en exception Domain et **ne laisse jamais fuir Dio**.

```dart
// lib/infrastructure/auth/dio.auth.repository.dart
class DioAuthRepository implements AuthRepository {
  final Dio _dio;
  const DioAuthRepository(this._dio);

  @override
  Future<OtpChallenge> requestOtp(PhoneNumber phone) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/request-otp', data: {'phone_number': phone.e164});
      return OtpChallenge.fromJson(res.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) throw UnknownPhoneNumberException(phone);
      if (e.response?.statusCode == 429) throw const RateLimitedException();
      rethrow;
    }
  }

  @override
  Future<Session> verifyOtp(PhoneNumber phone, OtpCode code, Device device) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/auth/verify-otp', data: {
        'phone_number': phone.e164, 'code': code.value,
        'device_id': device.id, if (device.name != null) 'device_name': device.name,
      });
      return _sessionFromJson(res.data!, device); // mapping JSON à la main → Domain
    } on DioException catch (e) {
      final c = e.response?.statusCode;
      if (c == 401) throw const InvalidOtpException();
      if (c == 410) throw const OtpExpiredException();
      rethrow;
    }
  }
}
```

### 6.3 Stockage du JWT + device (`SharedPreferences`)

On stocke le JWT et le device id via **`SharedPreferences`** — même choix que `kidflix`/`motorz`, plus simple à mettre en place. (Le port `SessionStore` reste abstrait : si un durcissement s'impose plus tard, basculer sur `flutter_secure_storage` ne touche **que** cette impl et son provider, rien d'autre.)

```dart
// lib/infrastructure/auth/shared_preferences.session_store.dart
class SharedPreferencesSessionStore implements SessionStore {
  static const _kJwt = 'tribu.jwt';
  static const _kDeviceId = 'tribu.device_id';
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<Device> readOrCreateDevice() async {
    final prefs = await _prefs;
    final existing = prefs.getString(_kDeviceId);
    if (existing != null) return Device(id: existing);
    final created = Device(id: const Uuid().v4());      // généré une fois, persistant
    await prefs.setString(_kDeviceId, created.id);
    return created;
  }

  @override
  Future<void> clear() async {
    final prefs = await _prefs;
    await prefs.remove(_kJwt);                          // logout : on garde le device id
  }
}
```

### 6.4 Cache local drift (lecture hors-ligne)

Le graphe familial visible (vue égocentrée) est **mis en cache** pour démarrage/consultation instantanés sans réseau. drift fournit les tables + DAO ; la lecture est servie depuis le cache, rafraîchie en arrière-plan quand le réseau est là.

```dart
// lib/infrastructure/cache/drift.persons_cache.repository.dart
class DriftPersonsCacheRepository implements PersonsCacheRepository {
  final AppDatabase _db;
  const DriftPersonsCacheRepository(this._db);

  Future<void> replaceView(EgocentricView view) => _db.transaction(() async {
        await _db.clearView();
        await _db.upsertPersons(view.persons);   // snapshot de la dernière vue filtrée
      });

  Future<EgocentricView?> readView() async { /* reconstruit depuis le cache */ }
}
```

> **Important** : le cache stocke la **vue déjà filtrée** par le serveur. On ne met jamais en cache une adresse tier B : ce qui n'a pas été reçu n'existe pas localement.

### 6.5 Riverpod : la chaîne d'injection

Trois niveaux, codegen `@riverpod` (modèle `songbook`) :

```dart
// 1) repository_provider : choisit l'impl (réel vs démo)
@riverpod
PersonsRepository personsRepository(Ref ref) {
  if (ref.watch(demoModeProvider)) return InMemoryPersonsRepository.seeded();
  return DioPersonsRepository(ref.watch(dioProvider));
}

// 2) service_provider : assemble le service
@riverpod
DirectoryService directoryService(Ref ref) =>
    DirectoryService(ref.watch(personsRepositoryProvider));

// 3) data provider : ce que l'UI watch (renvoie des DTO, expose AsyncValue)
@riverpod
Future<List<PersonDto>> directory(Ref ref) async {
  final mode = ref.watch(adminModeProvider);
  return ref.watch(directoryServiceProvider).directory(mode: mode);
}
```

L'UI fait `ref.watch(directoryProvider)` et reçoit un `AsyncValue<List<PersonDto>>`. Elle ignore tout de Dio, drift, du filtrage : c'est l'intérêt de la règle.

#### Le mode démo est un **état**, pas une constante de compilation

`demoModeProvider` est un `Notifier` (`DemoMode`, `infrastructure/providers/app.providers.dart`). Il naît de la compilation — `compiledDemoModeProvider`, vrai quand aucune `API_BASE_URL` n'est fournie — mais il peut basculer **en cours de route** : saisir le **numéro de démonstration** (`demoPhoneProvider`, `06 39 98 00 00`, plage ARCEP réservée à la fiction) sur l'écran de connexion appelle `enable()`, et tous les `*_repository_provider` qui le `watch` reprennent leur jumeau `InMemory*` — auth, personnes, foyers, liens, admin, calendrier, cache, `SessionStore`.

C'est ce qui donne un **compte de démonstration** aux relecteurs Apple et Google : la connexion passe par un SMS qu'ils ne peuvent pas recevoir, et ce numéro leur ouvre à la place une famille figée, sans réseau ni écriture réelle. La bascule vit en mémoire seulement : `logout()` (et la suppression de compte) appellent `reset()`, le redémarrage repart de la compilation.

```dart
if (phone == PhoneNumber.parse(ref.read(demoPhoneProvider))) {
  ref.read(demoModeProvider.notifier).enable();   // avant l'appel : c'est ce qui choisit le dépôt
}
```

---

## 7. Couche UI

**Rôle** : Flutter pur, pages & widgets. Consomme des providers, n'affiche que des DTO, ne contient **aucune** logique métier (au plus de la logique d'écran : champ de recherche, focus OTP…).

- **Pages** par feature dans `ui/pages/<feature>/`, suffixe `*.page.dart`. État local d'écran dans `ui/pages/<feature>/providers/*.provider.dart`.
- **Widgets** signature partagés dans `ui/widgets/` (suffixe `*.widget.dart` ou nom simple) : `MemberCard`, `LinkPill`, `OfflineBanner`, `TreeNodeCard`, `HouseholdMarker`.
- **Consommation** : `ConsumerWidget` / `ConsumerStatefulWidget`, `ref.watch(...)`, gestion `AsyncValue.when(data/loading/error)` (modèle `songbook`).

```dart
// lib/ui/pages/directory/directory.page.dart (extrait)
class DirectoryPage extends ConsumerWidget {
  const DirectoryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;                       // thème déjà en place
    final online = ref.watch(connectivityStatusProvider).value ?? true;
    final people = ref.watch(filteredDirectoryProvider);    // combine directory + recherche
    return Column(children: [
      if (!online) const OfflineBanner(),                   // bannière « Hors connexion »
      Expanded(child: people.when(
        data: (list) => ListView(children: [
          for (final p in list) MemberCard(person: p),      // p : PersonDto
        ]),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(message: '$e'),
      )),
    ]);
  }
}
```

---

## 8. Authentification & session

Reprend le flux **OTP/SMS** de `kidflix` et la **machine à états** scellée de `kidflix`/`motorz`, augmentée d'un état **`Claiming`** propre à Ma Tribu (la réclamation de fiche à la 1ʳᵉ connexion, BRIEF §6.7).

### 8.1 La machine à états

```dart
// lib/core/application/dtos/session_state.dart
sealed class SessionState { const SessionState(); }

/// Aucun token : saisie du numéro.
class Anonymous extends SessionState { const Anonymous(); }

/// OTP demandé, en attente du code (volatile, non persisté).
class OtpRequested extends SessionState {
  final PhoneNumber phone; final DateTime expiresAt;
  final DateTime resendAvailableAt;   // heure locale : à partir de quand redemander (§8.6)
  const OtpRequested({
    required this.phone, required this.expiresAt, required this.resendAvailableAt,
  });
}

/// Code vérifié mais fiche non encore réclamée → écran « Tu es bien Prénom Nom ? ».
class Claiming extends SessionState {
  final Session session; final Person candidate;
  const Claiming({required this.session, required this.candidate});
}

/// JWT + device en place, fiche réclamée : état nominal de l'app.
class Authenticated extends SessionState {
  final Session session;
  const Authenticated(this.session);
}
```

> Transitions : `Anonymous → OtpRequested` (requestOtp) · `OtpRequested → OtpRequested` (resendOtp, §8.6) · `OtpRequested → Claiming` (verifyOtp d'une fiche non réclamée) · `OtpRequested → Authenticated` (fiche déjà réclamée) · `Claiming → Authenticated` (confirmation) · `* → Anonymous` (logout).

### 8.2 Le `SessionController` (Riverpod, keepAlive)

C'est l'unique pilote des transitions ; il persiste via `SessionStore` et expose l'état observé par le router.

```dart
// lib/infrastructure/auth/providers/session.controller_provider.dart
@Riverpod(keepAlive: true)
class SessionController extends _$SessionController {
  @override
  SessionState build() => const Anonymous();

  Future<void> restore() async {                       // au boot
    final session = await ref.read(sessionStoreProvider).read();
    state = session == null ? const Anonymous() : Authenticated(session);
  }

  Future<RequestOtpResult> requestOtp(String raw) async { /* → OtpRequested */ }

  Future<VerifyOtpResult> verifyOtp(String rawCode) async {
    final current = state;
    if (current is! OtpRequested) return const VerifyOtpInvalid();
    final store = ref.read(sessionStoreProvider);
    final device = await store.readOrCreateDevice();
    final result = await ref.read(authServiceProvider).verifyOtp.execute(
      phone: current.phone, rawCode: rawCode, device: device);
    if (result is VerifyOtpSuccess) {
      await store.write(result.session);
      state = result.session.person.isClaimed
          ? Authenticated(result.session)
          : Claiming(session: result.session, candidate: result.session.person);
    }
    return result;
  }

  Future<void> confirmClaim() async { /* PATCH claimed_at, puis → Authenticated */ }
  Future<void> logout() async { /* DELETE device, store.clear(), → Anonymous */ }
}
```

### 8.3 Provider de session courante (pour l'intercepteur)

```dart
/// Session réelle : celle obtenue par OTP, la seule persistée.
@Riverpod(keepAlive: true)
Session? realSession(Ref ref) => switch (ref.watch(sessionControllerProvider)) {
  Claiming(:final session) || Authenticated(:final session) => session,
  _ => null,
};

/// Session courante : l'observation prend le pas sur la session réelle (§8.5).
@Riverpod(keepAlive: true)
Session? currentSession(Ref ref) =>
    ref.watch(impersonationProvider) ?? ref.watch(realSessionProvider);
```

L'`AuthInterceptor` (§6.1) lit `currentSessionProvider` ⇒ chaque requête protégée porte `Authorization: Bearer <jwt>` + `X-Device-Id`.

### 8.4 Suppression de compte (conformité stores)

Depuis **Réglages → « Supprimer mon compte »** (`DeleteAccountPage`), une personne connectée supprime son compte sans quitter l'app (exigence Apple/Google). Le « compte » **est** le numéro de téléphone (identité de connexion) : on le **retire** (plus de connexion possible) mais on **garde la fiche** (nœud de l'arbre, de nouveau gérée par les proches). Confirmé par **OTP/SMS**, sur le même socle que la connexion :

- **Port `AuthRepository`** : `requestAccountDeletionOtp(phone)` + `confirmAccountDeletion(phone, code)` → endpoints publics `POST /account/delete/{request-otp,confirm}` (impls `Dio`/`InMemory`).
- **`AuthService.deleteAccount(...)`** confirme côté serveur puis **efface session + cache** locaux (le device est déjà supprimé côté serveur).
- **`SessionController`** : `requestAccountDeletionOtp()` / `confirmAccountDeletion(rawCode)` utilisent le numéro de la personne connectée ; en cas de succès, l'état repasse à `Anonymous` → le routeur ramène à l'écran d'accueil.
- Ce parcours n'ayant **pas d'état de session** à porter (on est déjà `Authenticated`), `requestAccountDeletionOtp()` renvoie un `OtpRequestOutcome` (`core/application/dtos/`) : le message d'erreur *et* l'échéance du renvoi, que l'écran garde en état local. C'est le pendant de ce que `OtpRequested` fait pour la connexion (§8.6).

### 8.5 Observation (« voir l'app comme … », BRIEF §10.4)

Un super admin peut regarder l'app **avec la vue d'une autre personne**, en lecture seule. Toute la mécanique tient sur la substitution ci-dessus : aucun dépôt, aucun écran n'a à connaître l'observation — ils parlent au serveur avec le jeton servi par `currentSession` et reçoivent la vue de la personne observée.

- **`impersonationProvider`** (`infrastructure/auth/providers/impersonation.providers.dart`) : simple porteur de `Session?`, **sans aucune dépendance sur un service** — c'est ce qui permet à `currentSession` de le consulter sans cycle avec la couche réseau. **Jamais persisté** (une observation qui survit au redémarrage est un piège).
- **`viewerPerson`** : la personne dont on regarde l'app (l'observée, ou soi-même). C'est ce que les écrans affichent comme « moi » — pas `sessionController`, qui reste la session réelle.
- **Orchestration** : `ui/pages/admin/impersonation_actions.dart` (`startImpersonation` / `stopImpersonation`). Placée en couche UI parce qu'elle a besoin de l'`AdminService`, lequel dépend de la session.
- **`ImpersonationInterceptor`** (§6.1) : rejette localement toute requête non `GET`/`HEAD` pendant une observation, avec le même code que le serveur (`impersonation_read_only`). Un seul endroit plutôt qu'un bouton grisé par écran.
- **Cache** : `DirectoryService.loadView(useCache: false)` pendant une observation — le cache drift appartient à la personne connectée, sur son appareil. Sans réseau, une observation n'a donc pas lieu.
- **`egocentricView` / `adminPersons`** observent `impersonationProvider` : entrer ou sortir recharge la vue, sinon l'écran mélangerait les deux.
- **401 pendant une observation** = jeton court expiré ⇒ on retombe sur la session réelle au lieu de déconnecter.
- **Observation sans borne** — n'importe qui, dans n'importe quelle famille (mise au point) : deux verrous indépendants, et il faut les deux. `unboundedImpersonationEnabledProvider` (`infrastructure/providers/app.providers.dart`) = `kDebugMode && bool.fromEnvironment('IMPERSONATE_ANYONE')` — le `kDebugMode` garantit qu'un binaire de release compilé par mégarde avec le define n'ouvre rien ; et `SelfPerson.canImpersonateAnyone`, servi par l'API, que seule la ligne de commande pose. L'app ne s'accorde donc aucun droit : sans le second, le serveur répond 403/404 comme à tout le monde.
  - **Liste des cibles** : `impersonationCandidatesProvider` → `GET /admin/impersonation/candidates`, et **non** `adminPersons`, qui est bornée à sa propre famille par construction — un invariant qu'on ne veut pas rendre conditionnel. `autoDispose` (le défaut) : la liste meurt avec la feuille, rien d'une autre tribu ne traîne en mémoire. Jamais mise en cache (`AdminService.loadImpersonationCandidates`).
  - **Modèle à part** : `ImpersonationCandidate` / `CandidateFamily` (`core/domain/model/impersonation.dart`), plus pauvres qu'une `SelfPerson` — un nom, un rôle, l'état de réclamation. Le modèle *est* la minimisation : il n'a pas de champ où mettre un téléphone.
  - **Écrans** : `settings.page.dart` (la section « Observer quelqu'un », sous la bascule de mode) → `ui/pages/admin/impersonation_picker_sheet.dart` (choix groupé par famille) ; et le « Voir l'app comme … » de `admin_person_sheet.dart`, qui cesse d'écarter les pairs.
  - **`startImpersonation(ref, personId)`** prend un identifiant, pas une `SelfPerson` : les cibles hors famille ne sont connues que par leur nom, et c'est le serveur qui renvoie la fiche observée.

### 8.6 Renvoi d'un code (BRIEF §6.1)

Redemander un code, c'est **le même appel** que la première demande — `AuthRepository.requestOtp` — et le serveur arbitre : il consomme le code précédent, impose un délai de **60 s** et refuse avant (`resend_too_soon`). L'app ne fait qu'en rendre compte.

- **`OtpChallenge`** (`core/domain/model/`) : ce que répond le serveur, `expiresAt` + `resendAfter`. Le délai est une **durée**, pas une date — le décompte part de la réception, donc une horloge de téléphone fausse ne peut ni l'écourter ni l'allonger. `resendAvailableAt()` la convertit en échéance **locale**, celle que porte `OtpRequested`.
- **`SessionController.resendOtp()`** : refait la demande pour le numéro déjà en état, sans repasser par la saisie ni par la bascule du mode démo (déjà tranchée). Sur `ResendTooSoonException`, il **recale l'échéance sur le `retryAfter` du serveur** au lieu de tenir son propre décompte pour vrai.
- **`ResendCodeButton`** (`ui/widgets/`) : porte le décompte et se désactive tant qu'il court — il *dit* l'attente plutôt que de laisser cliquer pour un 429. Partagé par l'écran OTP et la suppression de compte. Il recalcule à chaque battement depuis l'échéance (et non par décrément) : au retour de veille, où les timers ont cessé de battre, le premier battement affiche la bonne valeur.

---

## 9. Navigation (go_router)

Modèle **`motorz`/`kidflix`** : un `GoRouter` Riverpod dont le `redirect` est piloté par `SessionState`, rafraîchi à chaque transition. **Pas de `context.go()` éparpillé** pour l'auth — la machine à états décide.

```dart
// lib/ui/router/app_router.dart
abstract final class AppRoutes {
  static const auth = '/auth';
  static const otp = '/auth/otp';
  static const claim = '/auth/claim';
  static const directory = '/';            // shell : Annuaire / Carte / Arbre
  static const birthdays = '/birthdays';
  static const settings = '/settings';
  static String person(String id) => '/person/$id';
}

String _targetFor(SessionState s) => switch (s) {
  Anonymous() => AppRoutes.auth,
  OtpRequested() => AppRoutes.otp,
  Claiming() => AppRoutes.claim,
  Authenticated() => AppRoutes.directory,
};

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionControllerProvider, (prev, next) {
    if (prev.runtimeType != next.runtimeType) refresh.value++;  // refresh sur changement d'état
  });
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.directory,
    refreshListenable: refresh,
    redirect: (context, st) {
      final session = ref.read(sessionControllerProvider);
      final target = _targetFor(session);
      final atAuth = st.matchedLocation.startsWith('/auth');
      if (session is Authenticated) return atAuth ? AppRoutes.directory : null;
      return st.matchedLocation == target ? null : target;       // force l'écran d'auth adéquat
    },
    routes: [
      GoRoute(path: AppRoutes.auth,  builder: (_, __) => const PhoneEntryPage()),
      GoRoute(path: AppRoutes.otp,   builder: (_, __) => const OtpPage()),
      GoRoute(path: AppRoutes.claim, builder: (_, __) => const ClaimPage()),
      // Shell : un seul écran, 3 vues du même graphe via segmented button
      ShellRoute(
        builder: (_, __, child) => SegmentedShell(child: child),
        routes: [
          GoRoute(path: AppRoutes.directory, builder: (_, __) => const DirectoryPage()),
          GoRoute(path: '/map',  builder: (_, __) => const MapPage()),
          GoRoute(path: '/tree', builder: (_, __) => const TreePage()),
        ],
      ),
      GoRoute(path: AppRoutes.birthdays, builder: (_, __) => const BirthdaysPage()),
      GoRoute(path: AppRoutes.settings,  builder: (_, __) => const SettingsPage()),
      GoRoute(path: '/person/:id', builder: (_, st) => PersonDetailPage(id: st.pathParameters['id']!)),
    ],
  );
}
```

- **Navigation typée** : on passe par `AppRoutes.person(id)`, jamais par des chaînes brutes (convention `motorz`).
- **Segmented button** : Annuaire / Carte / Arbre partagent le **même** `ShellRoute` (même donnée filtrée, on change la *représentation*). **Anniversaires** et **Réglages** sont hors du sélecteur (icônes header).

---

## 10. Hors-ligne : lecture en cache, écriture en ligne

> **Décision structurante (BRIEF §5 hors-périmètre, §9.3)** : on **ne reprend pas** la machinerie de synchronisation de `motorz` (`PendingQueue`, `SyncService` push/pull, dead-letter, écritures optimistes). Ma Tribu fait **lecture hors-ligne, écriture en ligne**, point.

Ce qu'on **reprend** de `motorz` :

- **`ConnectivityService`** (port) + `ConnectivityPlusService` (impl) + provider de statut.
- La **bannière hors-ligne** en tête d'écran.
- Le **cache de lecture** (ici drift au lieu du `LocalRecordStore` sqflite, mais même idée : servir la lecture localement).

Ce qu'on **ne reprend pas** : la file d'écritures et la résolution de conflits. À la place, **les actions d'édition sont verrouillées hors-ligne**.

```dart
// lib/infrastructure/connectivity/connectivity_plus.service.dart  (modèle motorz)
@Riverpod(keepAlive: true)
ConnectivityService connectivityService(Ref ref) {
  if (kIsWeb) return const AlwaysOnlineConnectivityService();
  final s = ConnectivityPlusService();
  ref.onDispose(s.dispose);
  return s;
}

@riverpod
Stream<bool> connectivityStatus(Ref ref) =>
    ref.watch(connectivityServiceProvider).watch();
```

**Politique d'écriture** : tout bouton d'édition (ajouter un lien, modifier une fiche, changer une adresse) lit `connectivityStatusProvider`. Hors-ligne → bouton désactivé + tooltip « Connecte-toi pour modifier ». Les services d'écriture (`PersonEditService`, `HouseholdService`) supposent le réseau et laissent remonter l'erreur réseau comme n'importe quelle erreur API (pas de file de reprise).

**Flux de lecture** :

```
ouverture app  →  drift.readView()  →  affichage instantané (dernier snapshot filtré)
                 ↘  en parallèle, si online :
                    GET /persons (vue égocentrée)  →  drift.replaceView(...)  →  rebuild
```

---

## 11. Vue égocentrée & données partagées

Le cœur produit (BRIEF §8) est **serveur**. L'app consomme **un** endpoint de vue égocentrée filtrée et en dérive ses trois écrans. C'est ce qui garantit la cohérence Annuaire ↔ Carte ↔ Arbre.

- **Un appel, trois vues** : `PersonsRepository.fetchView()` renvoie l'ensemble visible (personnes + foyers + liens atomiques + **libellé de parenté** + **tier** par personne). `DirectoryService` projette cet objet en `List<PersonDto>` (annuaire), `List<MapMarkerDto>` (carte, défunts exclus), `List<TreeNodeDto>` (arbre, défunts inclus avec ✝).
- **Filtrage côté serveur** : l'app ne reçoit jamais l'adresse exacte d'un tier B. Le masquage UI est une seconde barrière, pas la seule.
- **Mode super_admin** : un `adminModeProvider` (normal ↔ super) ajoute `?mode=…` à la requête de vue. Bascule depuis Réglages, indicateur visible quand le mode super est actif. Côté UI, `canEdit` (porté par le DTO) suffit à afficher/masquer les actions ; la vérité d'autorisation reste serveur.

```dart
// lib/infrastructure/providers/admin_mode.provider.dart
@Riverpod(keepAlive: true)
class AdminModeController extends _$AdminModeController {
  @override AdminMode build() => AdminMode.normal;          // défaut : expérience bornée
  void toggle() => state = state == AdminMode.normal ? AdminMode.superView : AdminMode.normal;
}
```

---

## 12. Carte Mapbox

- **Rendu** : `mapbox_maps_flutter` dans `ui/pages/map/`. Un **marqueur par foyer** visible (regroupe les habitants), tap → bottom sheet des habitants → fiches.
- **Granularité par tier** : tier A au point exact (lat/lng du foyer), tier B épinglé au centre-ville (le serveur ne renvoie que ça).
- **Token** : `MAPBOX_TOKEN` injecté par `--dart-define` (pas de secret commité).
- **Géocodage** : fait **côté serveur** à l'enregistrement de l'adresse. Un port `GeocodeService` (impl `mapbox.geocode.service.dart`) reste prévu côté app **uniquement** si on veut un aperçu/autocomplétion d'adresse à la saisie — optionnel en v1.

```dart
@riverpod
String mapboxToken(Ref ref) =>
    const String.fromEnvironment('MAPBOX_TOKEN');           // --dart-define
```

---

## 13. Thème & design system

**Déjà en place** dans [`lib/ui/theme/app_colors.dart`](lib/ui/theme/app_colors.dart) — exactement le pattern `kidflix`/`motorz` :

- `TribuPalette` : tokens bruts (sauge, terracotta, crème, espresso pour le sombre).
- `AppColors extends ThemeExtension<AppColors>` : tokens **sémantiques** (`background`, `accent`, `terracotta`, `extendedBg`, `deceased`…), variantes `.light` / `.dark`.
- Accès via `context.appColors` (extension `AppColorsX`).
- `tribuLightScheme` / `tribuDarkScheme` (Material 3, `fromSeed(sage)` + overrides), assemblés par `AppThemeData.buildLightTheme()` / `buildDarkTheme()`.

Reste à câbler au scaffolding :

- **Typo** via `google_fonts` : *Fraunces* (titres/display) + *Inter* (corps), injectés dans le `textTheme` de `AppThemeData._build` (le commentaire l'indique déjà ligne 246).
- **Pastilles de lien** (`LinkPill`) mappant `LinkCategory` → couleur : parent → `terracotta`, fratrie → `accent` (sauge), famille étendue → `extendedBg` (beige), défunt → `deceased`.

> v1 = thème clair ; le sombre est déjà déclinable (palette espresso prête). Material 3 partout.

---

## 14. Bootstrap (`main.dart`)

Modèle `songbook`/`motorz` : **`ProviderContainer` manuel** pour pré-initialiser (logger, device id, restauration de session, migrations drift) **avant** `runApp`, plus les **handlers d'erreurs globaux**. L'app attend la restauration de session via un `bootstrapProvider` (modèle `kidflix`) avant d'afficher le routeur.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  final logger = container.read(loggerProvider);
  _installErrorHandlers(logger);                          // FlutterError.onError + PlatformDispatcher.onError

  if (!kIsWeb) {
    try { await container.read(appDatabaseProvider).migrate(); }  // cache drift
    catch (e, s) { logger.error('db.migrate_failed', error: e, stack: s); }
  }
  await container.read(apiBaseUrlProvider.future);        // config --dart-define
  await container.read(sessionControllerProvider.notifier).restore(); // JWT depuis SharedPreferences

  runApp(UncontrolledProviderScope(container: container, child: const MaTribuApp()));
}

class MaTribuApp extends ConsumerWidget {
  const MaTribuApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Ma Tribu',
    theme: AppThemeData.buildLightTheme(),
    darkTheme: AppThemeData.buildDarkTheme(),
    routerConfig: ref.watch(appRouterProvider),           // redirect piloté par SessionState
  );
}
```

> Le [`main.dart`](lib/main.dart) actuel est un splash provisoire (`MaterialApp` + logo). Il sera remplacé par ce bootstrap quand auth + router seront en place (étape 2 du §19).

---

## 15. Conventions de code

| Sujet | Règle |
|---|---|
| **Imports** | Absolus uniquement : `package:family_directory/...`. Jamais de `../`. |
| **Modèles & JSON** | Écrits à la main (`fromJson`/`toJson` explicites). Pas de `freezed`/`json_serializable`. |
| **Codegen** | `build_runner` réservé à **Riverpod** (`*.g.dart`) et **drift**. |
| **Nommage fichiers** | Domain : `person.dart`, `person.repository.dart` (port). Application : `*.service.dart`, `*.usecase.dart`, `*.dto.dart`. Infra : `dio.*.repository.dart`, `in_memory.*.repository.dart`, `drift.*.repository.dart`, `shared_preferences.*.dart`. UI : `*.page.dart`, `*.widget.dart`, `*.provider.dart`. |
| **Nommage classes** | Interface `XRepository`/`XService` ; impls `DioX`, `InMemoryX`, `DriftX`, `SharedPreferencesX` ; DTO `XDto` ; usecase `XUseCase`. |
| **Jumeaux** | Chaque port a son `InMemory*` (tests + démo/web). Sélection via `demoModeProvider` dans le `*_repository_provider` — état, pas constante : le numéro de démonstration bascule l'app en mémoire à l'exécution (§6.5). |
| **Riverpod** | `@riverpod` (codegen), `keepAlive` pour le transverse (Dio, session, connectivité, router). Providers dans `infrastructure/**/providers/` ; état d'écran dans `ui/pages/**/providers/`. |
| **Erreurs** | L'infra traduit les erreurs HTTP en exceptions **Domain** ; l'UI n'attrape jamais de `DioException`. |
| **Config** | `--dart-define` (`API_BASE_URL`, `MAPBOX_TOKEN`), pas de flavors, pas de secrets commités. |
| **Commits** | Conventionnels, en français (`feat:`, `fix:`, `docs:`) — alimente `semantic-release` (cf. BRIEF §12). |

---

## 16. Dépendances (`pubspec.yaml`)

**Déjà présentes** : `flutter_riverpod ^3.3.1`, `riverpod_annotation ^4.0.2`, `flutter_svg ^2.0.17`, `cupertino_icons` · dev : `riverpod_generator ^4.0.3`, `build_runner ^2.13.1`, `flutter_lints ^6.0.0`, `flutter_launcher_icons ^0.14.4`.

**À ajouter** (versions indicatives — à figer au scaffolding, alignées sur les apps de référence) :

```yaml
dependencies:
  dio: ^5.9.0                    # HTTP (kidflix)
  go_router: ^16.2.4             # navigation (kidflix)
  shared_preferences: ^2.5.4     # JWT + device (kidflix/motorz)
  drift: ^2.30.0                 # cache local lecture (songbook)
  drift_flutter: ^0.2.8
  sqlite3_flutter_libs: ^0.5.0
  path: ^1.9.1
  path_provider: ^2.1.5
  connectivity_plus: ^6.1.0      # online/offline (motorz)
  mapbox_maps_flutter: ^2.4.0    # carte
  google_fonts: ^6.2.1           # Fraunces + Inter
  package_info_plus: ^8.1.0      # X-App-Version
  uuid: ^4.5.1                   # device id + ids client

dev_dependencies:
  drift_dev: ^2.30.0
```

---

## 17. Tests

- **Domain & Application** : tests unitaires purs (sans Flutter/Riverpod). On instancie un service avec un `InMemory*` repository et on vérifie le comportement (mapping DTO, bornes de saisie client, transitions de la machine à états).
- **Pas de mocks** (modèle `motorz`) : les jumeaux `InMemory*` servent de doublures.
- **Arborescence** : `test/` miroite `lib/` (`test/core/application/...`, `test/infrastructure/...`).
- **Widget tests** : sur les composants signature (`MemberCard`, `LinkPill`, `OfflineBanner`) avec un `ProviderScope` surchargé (`overrideWithValue`) pour injecter des DTO fixes.

```dart
test('verifyOtp d\'une fiche non réclamée → Claiming', () async {
  final container = ProviderContainer(overrides: [
    authRepositoryProvider.overrideWithValue(InMemoryAuthRepository.unclaimed()),
    sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
  ]);
  final ctrl = container.read(sessionControllerProvider.notifier);
  await ctrl.requestOtp('+33612345678');
  await ctrl.verifyOtp('123456');
  expect(container.read(sessionControllerProvider), isA<Claiming>());
});
```

---

## 18. Ce qu'on reprend / ce qu'on adapte

| Brique | Source | Décision Ma Tribu |
|---|---|---|
| Découpage hexagonal 4 couches | `songbook-app` | **Repris tel quel.** |
| Règle Provider → Service → Repository, DTO frontière UI | `songbook-app` | **Repris tel quel.** |
| Intercepteurs Dio (Auth + Version), traduction d'erreurs | `songbook`/`kidflix` | **Repris** (`Authorization` + `X-Device-Id` + `X-App-Version`). |
| Jumeaux `InMemory*`, mode démo | `songbook`/`motorz` | **Repris** (sélection via `demoModeProvider`). |
| Bootstrap `main.dart` (container manuel + error handlers) | `songbook`/`motorz` | **Repris.** |
| `go_router` + redirect piloté par `SessionState` | `motorz`/`kidflix` | **Repris**, avec un shell segmenté (Annuaire/Carte/Arbre). |
| Machine à états de session scellée | `kidflix`/`motorz` | **Adaptée** : ajout de l'état **`Claiming`** (réclamation). |
| Flux OTP/SMS, value objects `PhoneNumber`/`OtpCode` | `kidflix` | **Repris** (téléphone **international** E.164). |
| Connectivité + bannière hors-ligne | `motorz` | **Repris.** |
| Cache local de lecture | `motorz` (idée) / `songbook` (drift) | **Adapté** : **drift**, snapshot de la vue filtrée. |
| `PendingQueue` / `SyncService` / écritures optimistes / dead-letter | `motorz` | **Écarté** : écriture **en ligne uniquement** (BRIEF §5 hors-périmètre). |
| Stockage du token (JWT + device) | `kidflix`/`motorz` = `SharedPreferences` | **Repris** : `SharedPreferences` (port `SessionStore` abstrait → durcissement possible plus tard sans toucher le reste). |
| Profils façon Netflix + PIN bcrypt | `kidflix` | **Écarté** : 1 personne = 1 compte, pas de PIN. |
| Moteur de parenté embarqué | — | **Écarté** : la parenté + le tier sont **calculés serveur**, l'app les affiche. |
| `AppColors` `ThemeExtension`, `context.appColors` | `kidflix`/`motorz` | **Repris** (déjà en place). |

---

## 19. Ordre de mise en place

Aligné sur l'ordre de réalisation du BRIEF (§13), côté app :

1. **Squelette des couches** : créer `core/domain`, `core/application`, `infrastructure`, `ui` ; déplacer le thème ; brancher `google_fonts`. Ajouter les dépendances (§16).
2. **Auth + session + navigation** : value objects `PhoneNumber`/`OtpCode`, `AuthRepository` (+ `Dio`/`InMemory`), `SessionStore` (SharedPreferences), `SessionController` (machine à états + `Claiming`), `AuthInterceptor`, `go_router` + redirect, écrans téléphone/OTP/réclamation. Remplacer le splash provisoire par le bootstrap (§14).
3. **Annuaire** : `PersonsRepository` (vue égocentrée), `DirectoryService`, `PersonDto`, page Annuaire + recherche + `MemberCard`/`LinkPill`.
4. **Cache drift + hors-ligne** : `AppDatabase`, `DriftPersonsCacheRepository`, `ConnectivityService` + `OfflineBanner`, verrouillage des écritures.
5. **Carte** : `mapbox_maps_flutter`, `MapMarkerDto`, marqueurs par foyer/tier.
6. **Arbre** : `TreeNodeDto`, rendu ego-centré + affichage des défunts (✝).
7. **Édition** : bottom sheet ajout/édition (lien parent/enfant/conjoint), bloc Foyer (« a sa propre adresse »), `PersonEditService`/`HouseholdService` (en ligne).
8. **Anniversaires** : `BirthdaysPage` + abonnement webcal `.ics` (URL fournie par l'API).
9. **Réglages & mode** : profil, bascule `AdminMode` (super_admin), thème sombre.
10. **Finitions** : photos, notifications push d'anniversaire, observabilité (logger Signoz façon `songbook`).

---

> **Source de vérité produit** : [`../BRIEF.md`](../BRIEF.md). Ce document décrit *comment* l'app est construite ; le BRIEF décrit *quoi* et *pourquoi*. En cas de doute sur une règle métier (visibilité, rôles, réclamation), le BRIEF tranche.
