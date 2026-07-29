import 'package:familydirectory/core/application/dtos/session_state.dart';
import 'package:familydirectory/infrastructure/auth/providers/auth.providers.dart';
import 'package:familydirectory/ui/pages/admin/admin.page.dart';
import 'package:familydirectory/ui/pages/auth/claim.page.dart';
import 'package:familydirectory/ui/pages/auth/otp.page.dart';
import 'package:familydirectory/ui/pages/auth/phone_entry.page.dart';
import 'package:familydirectory/ui/pages/birthdays/birthdays.page.dart';
import 'package:familydirectory/ui/pages/directory/directory.page.dart';
import 'package:familydirectory/ui/pages/household_detail/household_detail.page.dart';
import 'package:familydirectory/ui/pages/map/map.page.dart';
import 'package:familydirectory/ui/pages/person_detail/person_detail.page.dart';
import 'package:familydirectory/ui/pages/settings/delete_account.page.dart';
import 'package:familydirectory/ui/pages/settings/settings.page.dart';
import 'package:familydirectory/ui/pages/shell/segmented_shell.dart';
import 'package:familydirectory/ui/pages/tree/tree.page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const auth = '/auth';
  static const otp = '/auth/otp';
  static const claim = '/auth/claim';
  static const directory = '/';
  static const map = '/map';
  static const tree = '/tree';
  static const birthdays = '/birthdays';
  static const settings = '/settings';
  static const deleteAccount = '/settings/delete-account';
  static const admin = '/settings/admin';
  static String person(String id) => '/person/$id';
  static String household(String id) => '/household/$id';
}

String _targetFor(SessionState s) => switch (s) {
  SessionRestoring() || Anonymous() => AppRoutes.auth,
  OtpRequested() => AppRoutes.otp,
  Claiming() => AppRoutes.claim,
  Authenticated() => AppRoutes.directory,
};

/// GoRouter dont le `redirect` est piloté par la machine à états de session
/// (ARCHITECTURE §9). Provider manuel (pas de codegen) pour rester simple.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionControllerProvider, (prev, next) {
    if (prev.runtimeType != next.runtimeType) refresh.value++;
  });
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.directory,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionControllerProvider);
      final target = _targetFor(session);
      final atAuth = state.matchedLocation.startsWith('/auth');
      if (session is Authenticated) {
        return atAuth ? AppRoutes.directory : null;
      }
      return state.matchedLocation == target ? null : target;
    },
    routes: [
      GoRoute(path: AppRoutes.auth, builder: (_, _) => const PhoneEntryPage()),
      GoRoute(path: AppRoutes.otp, builder: (_, _) => const OtpPage()),
      GoRoute(path: AppRoutes.claim, builder: (_, _) => const ClaimPage()),
      ShellRoute(
        builder: (_, _, child) => SegmentedShell(child: child),
        routes: [
          GoRoute(path: AppRoutes.directory, builder: (_, _) => const DirectoryPage()),
          GoRoute(path: AppRoutes.map, builder: (_, _) => const MapPage()),
          GoRoute(path: AppRoutes.tree, builder: (_, _) => const TreePage()),
        ],
      ),
      GoRoute(path: AppRoutes.birthdays, builder: (_, _) => const BirthdaysPage()),
      GoRoute(path: AppRoutes.settings, builder: (_, _) => const SettingsPage()),
      GoRoute(
        path: AppRoutes.deleteAccount,
        builder: (_, _) => const DeleteAccountPage(),
      ),
      GoRoute(path: AppRoutes.admin, builder: (_, _) => const AdminPage()),
      GoRoute(
        path: '/person/:id',
        builder: (_, state) => PersonDetailPage(personId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/household/:id',
        builder: (_, state) => HouseholdDetailPage(householdId: state.pathParameters['id']!),
      ),
    ],
  );
});
