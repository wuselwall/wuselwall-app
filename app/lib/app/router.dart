import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as flutter;
import 'package:flutter/widgets.dart' as widgets;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/server_session.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_list_page.dart';
import 'package:wuselwall/features/calendar/domain/external_calendar.dart';
import 'package:wuselwall/features/calendar/ui/event_edit_args.dart';
import 'package:wuselwall/features/calendar/ui/event_editor_page.dart';
import 'package:wuselwall/features/calendar/ui/event_template_page.dart';
import 'package:wuselwall/features/calendar/ui/import_event_page.dart';
import 'package:wuselwall/features/calendar/ui/settings/baseline_page.dart';
import 'package:wuselwall/features/calendar/ui/settings/external_calendar_form_page.dart';
import 'package:wuselwall/features/calendar/ui/settings/external_calendars_page.dart';
import 'package:wuselwall/features/calendar/ui/settings/feed_tokens_page.dart';
import 'package:wuselwall/features/home/ui/register_home_page.dart';
import 'package:wuselwall/features/household/application/functions_choice.dart';
import 'package:wuselwall/features/household/application/household_providers.dart';
import 'package:wuselwall/features/household/domain/household_models.dart';
import 'package:wuselwall/features/household/ui/deleted_family_page.dart';
import 'package:wuselwall/features/household/ui/functions_page.dart';
import 'package:wuselwall/features/household/ui/members_page.dart';
import 'package:wuselwall/features/household/ui/new_family_page.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/application/first_run.dart';
import 'package:wuselwall/features/identity/application/pairing_providers.dart';
import 'package:wuselwall/features/identity/application/sign_in_choice.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/domain/pairing.dart';
import 'package:wuselwall/features/identity/ui/acting_profile_bar.dart';
import 'package:wuselwall/features/identity/ui/device_pair_page.dart';
import 'package:wuselwall/features/invitations/domain/invitation.dart';
import 'package:wuselwall/features/invitations/ui/invite_code_page.dart';
import 'package:wuselwall/features/invitations/ui/invite_pending_page.dart';
import 'package:wuselwall/features/invitations/ui/join_invite_page.dart';
import 'package:wuselwall/features/region/ui/holidays_page.dart';
import 'package:wuselwall/features/reminders/ui/reminders_page.dart';
import 'package:wuselwall/features/search/ui/search_page.dart';
import 'package:wuselwall/features/settings/application/settings_access.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/ui/family_members_page.dart';
import 'package:wuselwall/features/settings/ui/family_page.dart';
import 'package:wuselwall/features/settings/ui/member_page.dart';
import 'package:wuselwall/features/settings/ui/own_settings_page.dart';
import 'package:wuselwall/features/settings/ui/settings_group_page.dart';
import 'package:wuselwall/features/settings/ui/settings_group_text.dart';
import 'package:wuselwall/features/settings/ui/settings_page.dart';
import 'package:wuselwall/features/setup/ui/claim_page.dart';
import 'package:wuselwall/features/setup/ui/email_code_page.dart';
import 'package:wuselwall/features/setup/ui/enrol_page.dart';
import 'package:wuselwall/features/setup/ui/first_run_page.dart';
import 'package:wuselwall/features/setup/ui/mfa_challenge_page.dart';
import 'package:wuselwall/features/setup/ui/pair_page.dart';
import 'package:wuselwall/features/setup/ui/password_reset_page.dart';
import 'package:wuselwall/features/setup/ui/register_device_page.dart';
import 'package:wuselwall/features/setup/ui/setup_page.dart';
import 'package:wuselwall/features/setup/ui/sign_in_choice_page.dart';
import 'package:wuselwall/features/setup/ui/sign_in_page.dart';
import 'package:wuselwall/features/setup/ui/splash_page.dart';
import 'package:wuselwall/features/setup/ui/wizard_page.dart';
import 'package:wuselwall/features/system/ui/system_page.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const setup = '/setup';
  static const wizard = '/setup/household';
  static const claim = '/setup/claim';
  static const signIn = '/setup/sign-in';
  static const emailCode = '/setup/email-code';
  static const signInChoice = '/setup/sign-in-choice';
  static const passwordReset = '/setup/password-reset';
  static const enrol = '/setup/enrol';
  static const pair = '/setup/pair';
  static const firstRun = '/first-run';
  static const devicePair = '/settings/devices/pair';
  static const mfa = '/setup/mfa';
  static const register = '/setup/register';
  static const newFamily = '/setup/new-family';
  static const deletedFamily = '/setup/deleted-family';
  static const invitePending = '/setup/invitations';
  static const joinInvite = '/setup/join';
  static const inviteCode = '/setup/invite';
  static const welcomeMembers = '/welcome/members';
  static const welcomeFunctions = '/welcome/functions';
  static const home = '/';
  static const settings = '/settings';

  /// The old one-page "Household settings" (before the groups): opens [settings].
  static const householdSettings = '/settings/household';

  // The groups of Einstellungen (specs/21), each its own page under /settings.
  static const settingsPersonal = '/settings/personal';
  static const settingsFamily = '/settings/family';
  static const settingsTasks = '/settings/tasks';
  static const settingsCalendar = '/settings/calendar-school';
  static const settingsMeals = '/settings/meals';
  static const settingsShopping = '/settings/shopping';
  static const settingsRituals = '/settings/rituals';
  static const settingsCelebrations = '/settings/celebrations';
  static const settingsKitchen = '/settings/kitchen-wall';
  static const settingsDevices = '/settings/devices';
  static const settingsAccount = '/settings/account';
  static const settingsServer = '/settings/server';
  static const settingsHelp = '/settings/help';

  /// The group pocket money adds while it is on (specs/31).
  static const settingsPocketMoney = '/settings/pocket-money';

  // Pages inside a group.
  static const familyProfile = '/settings/family/profile';
  static const settingsMembers = '/settings/members';
  static const member = '/settings/member';
  static const shoppingListEdit = '/shopping/list';
  static const system = '/system';
  static const shoppingHistory = '/shopping/history';

  /// The shopping trip: a full screen, outside the home shell, without the app bar and
  /// the navigation (specs/09).
  static const shoppingTrip = '/shopping/trip';
  static const eventNew = '/calendar/new';
  static const eventEdit = '/calendar/edit';
  static const eventImport = '/calendar/import';
  static const recipes = '/meals/recipes';
  static const recipeEdit = '/meals/recipes/edit';
  static const recipeView = '/meals/recipes/view';
  static const schoolSetup = '/school/setup';
  static const timetableEdit = '/school/timetable';

  /// The guided timetable setup (issue #388). `extra`: a `TimetableSetupArgs`; or the
  /// query `child=<id>&school=<id>`.
  static const timetableSetup = '/school/timetable-setup';
  static const feedTokens = '/settings/feeds';
  static const externalCalendars = '/settings/calendars';
  static const externalCalendarNew = '/settings/calendars/new';
  static const externalCalendarEdit = '/settings/calendars/edit';
  static const baselines = '/settings/baselines';
  static const birthdayList = '/settings/birthdays';
  static const reminders = '/settings/reminders';

  /// Ferien and free days of the family (core, specs/15 "Holidays"); a guardian's page.
  static const holidays = '/settings/holidays';
  static const shortcuts = '/settings/shortcuts';

  /// Wetter und Karten: the opt-in services (ADR-023); a guardian's page.
  static const servicesSettings = '/settings/services';

  /// The search (FR-10.3). Query `scope=events`: appointments only ([searchPath]).
  static const search = '/search';

  /// The search page, over everything or over the [events] only.
  static String searchPath({bool events = false}) =>
      events ? '$search?scope=events' : search;

  /// A settings group's page with the row [rowId] in view (`SettingsItem.rowId`).
  static String settingsRow(String groupRoute, String rowId) =>
      '$groupRoute?row=${Uri.encodeQueryComponent(rowId)}';

  // Trips (specs/30). The static paths come before the `:id` ones in the router.
  static const trips = '/trips';

  /// Wohin?: discovery. `extra`: a `DateTimeRange` to look at, or none.
  static const tripDiscover = '/trips/discover';

  /// Zeitfenster. Query `trip=<id>`: the idea a chosen window is for.
  static const tripWindows = '/trips/windows';

  /// One trip. [tripPath] fills the id in.
  static const tripPathTemplate = '/trips/:id';

  /// Comparing and combining. Query `kind=transport|stay|rental`. [tripComparePath].
  static const tripComparePathTemplate = '/trips/:id/compare';

  /// An entry. `extra`: a `TripEntryArgs`. [tripEntryPath].
  static const tripEntryPathTemplate = '/trips/:id/entry';

  /// The page of the trip [id].
  static String tripPath(String id) => '$trips/${Uri.encodeComponent(id)}';

  /// The comparison of the trip [id], on [kind] (transport, stay or rental).
  static String tripComparePath(String id, {EntryKind? kind}) =>
      '${tripPath(id)}/compare${kind == null ? '' : '?kind=${kind.wire}'}';

  /// The entry page of the trip [id]; pass a `TripEntryArgs` as the `extra`.
  static String tripEntryPath(String id) => '${tripPath(id)}/entry';

  /// Pocket money (specs/31): every child's account for the adults, a guardian's page.
  static const pocketMoney = '/pocket-money';

  /// One child's account. [pocketMoneyChild] fills the id in.
  static const pocketMoneyChildTemplate = '/pocket-money/child/:id';

  /// The account of the child [id].
  static String pocketMoneyChild(String id) =>
      '$pocketMoney/child/${Uri.encodeComponent(id)}';

  /// The windows page, for the idea [tripId] when given.
  static String tripWindowsPath({String? tripId}) => tripId == null
      ? tripWindows
      : '$tripWindows?trip=${Uri.encodeComponent(tripId)}';

  static bool isSetup(String path) =>
      path == setup || path.startsWith('$setup/');
}

/// Einstellungen and every page below it.
bool isSettingsPath(String path) =>
    path == Routes.settings || path.startsWith('${Routes.settings}/');

/// The same Settings access rules apply to both direct links and pushed pages.
String? settingsRedirect(SettingsAccess access, String path) {
  if (!isSettingsPath(path)) return null;
  return switch (access) {
    SettingsAccess.full => null,
    SettingsAccess.none => Routes.home,
    SettingsAccess.own =>
      path == Routes.settings || path == Routes.settingsPersonal
          ? null
          : Routes.settings,
  };
}

/// What every settings page stands in. The redirect of the router covers navigation with
/// `go`, but a page opened with `push` (the gear does) sits above the location the router
/// re-checks, so the page watches who is acting itself: when that person may no longer see
/// it (the wall's 60 s idle return, someone else tapping their avatar) it shows nothing and
/// moves on at once rather than leave stale content up. The wall also goes back to nobody
/// after 60 s without a touch, and the home board that counts that is not under a settings
/// page, so settings count it themselves.
class _SettingsScope extends ConsumerWidget {
  const _SettingsScope({required this.path, required this.child});

  final String path;
  final widgets.WidgetBuilder child;

  @override
  widgets.Widget build(widgets.BuildContext context, WidgetRef ref) {
    final target = settingsRedirect(ref.watch(settingsAccessProvider), path);
    if (target != null) {
      widgets.WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(target);
      });
      return const widgets.SizedBox.shrink();
    }
    final page = child(context);
    return ref.watch(deviceProvider).value?.deviceClass == DeviceClass.kiosk
        ? IdleReverter(child: page)
        : page;
  }
}

/// Builds a Flutter MaterialPage explicitly. GoRouter's default app-type
/// detection checks a separate MaterialApp package and misses WuselWall's
/// Flutter MaterialApp.router, otherwise disabling platform page transitions.
/// A module builds its pages ([FamilyModule.routes]) with it too, so a page under
/// `/settings` stands in the same [_SettingsScope] wherever it is declared.
GoRoute materialRoute({
  required String path,
  required widgets.Widget Function(widgets.BuildContext, GoRouterState) builder,
  List<RouteBase> routes = const [],
}) {
  final page = isSettingsPath(path)
      ? (widgets.BuildContext context, GoRouterState state) => _SettingsScope(
          path: path,
          child: (context) => builder(context, state),
        )
      : builder;
  return _plainRoute(path: path, builder: page, routes: routes);
}

GoRoute _plainRoute({
  required String path,
  required widgets.Widget Function(widgets.BuildContext, GoRouterState) builder,
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  pageBuilder: (context, state) => flutter.MaterialPage<void>(
    key: state.pageKey,
    name: state.name ?? state.path,
    arguments: <String, String>{
      ...state.pathParameters,
      ...state.uri.queryParameters,
    },
    restorationId: state.pageKey.value,
    child: widgets.Builder(builder: (context) => builder(context, state)),
  ),
  routes: routes,
);

/// One router; what it shows is decided by the device record behind the session:
/// not enrolled → setup screens, enrolled → home in the device's register.
final routerProvider = Provider<GoRouter>((ref) {
  // Re-evaluate redirects whenever the device (or its loading state) changes.
  final refresh = ValueNotifier<int>(0);
  final setup = ref.read(serverSessionProvider).setupPending;
  void refreshSetup() => refresh.value++;
  setup.addListener(refreshSetup);
  ref.onDispose(() => setup.removeListener(refreshSetup));
  ref
    ..listen(sessionStateProvider, (_, _) => refresh.value++)
    ..listen(pendingFirstRunProvider, (_, _) => refresh.value++)
    ..listen(signInChoiceOwedProvider, (_, _) => refresh.value++)
    ..listen(functionsChoiceOwedProvider, (_, _) => refresh.value++)
    // Whoever acts decides what settings they may open; a change (the wall's idle
    // return, a switch to someone else) moves a settings page they may no longer see.
    ..listen(settingsAccessProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  String? redirect(widgets.BuildContext context, GoRouterState state) {
    final path = state.matchedLocation;
    // No page has this location (a link of a newer or older app, a mistyped address):
    // it goes where an empty location would, never to go_router's error page.
    final unknown = state.error != null;
    final session = ref.read(sessionStateProvider);
    // A setup link brought the key: the claim (S1) replaces the front door until the
    // person leaves it or the key is used (specs/20 "Claiming the server").
    if (session.value is SignedOut &&
        setup.value &&
        (path == Routes.setup || path == Routes.splash)) {
      return Routes.claim;
    }

    // First evaluation: wait, but never flash the setup screen.
    if (!session.hasValue && !session.hasError) {
      return path == Routes.splash ? null : Routes.splash;
    }

    // The one-page household settings became the groups of Einstellungen.
    if (path == Routes.householdSettings) return Routes.settings;

    // The System page is a developer tool and does not exist in release builds.
    if (path == Routes.system) return kDebugMode ? null : Routes.home;

    return switch (session.value) {
      NeedsMfa() => path == Routes.mfa ? null : Routes.mfa,
      NeedsRegistration() => path == Routes.register ? null : Routes.register,
      // A new account answers E3 once, before it starts or joins a family.
      NeedsHousehold() when ref.read(signInChoiceOwedProvider) =>
        path == Routes.signInChoice ? null : Routes.signInChoice,
      // A deleted family the account can restore or leave (specs/20 J6).
      NeedsHousehold(:final account) when account.deletedHousehold != null =>
        path == Routes.deletedFamily ? null : Routes.deletedFamily,
      NeedsHousehold(:final account, :final hasStoredInvite) =>
        _householdRedirect(path, account, hasStoredInvite, state.extra),
      // A founder who has just created the household sees H2 once, before Today.
      Ready() when ref.read(onboardingPlanProvider) != null =>
        path == Routes.welcomeMembers ? null : Routes.welcomeMembers,
      // Then the functions, once, on the device that created the family.
      Ready() when ref.read(functionsChoiceOwedProvider) =>
        path == Routes.welcomeFunctions ? null : Routes.welcomeFunctions,
      Ready() =>
        settingsRedirect(ref.read(settingsAccessProvider), path) ??
            _offModuleRedirect(ref, path) ??
            _readyRedirect(ref, path) ??
            (unknown ? Routes.home : null),
      // SignedOut, or an error on first load (the splash page shows it).
      _ =>
        session.hasError
            ? (path == Routes.splash ? null : Routes.splash)
            : (Routes.isSetup(path) &&
                      !unknown &&
                      path != Routes.mfa &&
                      path != Routes.register &&
                      path != Routes.newFamily
                  ? null
                  : Routes.setup),
    };
  }

  final coreRoutes = <RouteBase>[
    materialRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
    materialRoute(
      path: Routes.setup,
      builder: (_, _) => const SetupPage(),
      routes: [
        materialRoute(path: 'household', builder: (_, _) => const WizardPage()),
        materialRoute(
          path: 'invite',
          builder: (_, state) => InviteCodePage(
            initialSecret: state.extra is String
                ? state.extra! as String
                : null,
          ),
        ),
        materialRoute(
          path: 'invitations',
          builder: (_, _) => const InvitePendingPage(),
        ),
        materialRoute(
          path: 'join',
          builder: (_, state) => JoinInvitePage(
            pending: state.extra is PendingInvitation
                ? state.extra! as PendingInvitation
                : null,
          ),
        ),
        materialRoute(
          path: 'new-family',
          builder: (_, _) => Consumer(
            builder: (_, ref, _) {
              final s = ref.watch(sessionStateProvider).value;
              return NewFamilyPage(
                account: s is NeedsHousehold ? s.account : null,
              );
            },
          ),
        ),
        // An address travels in the navigation state, never in the location: on the
        // web a location lands in the browser's history (F25).
        materialRoute(
          path: 'claim',
          builder: (_, state) => ClaimPage(initialEmail: _email(state)),
        ),
        materialRoute(
          path: 'sign-in',
          builder: (_, state) => SignInPage(initialEmail: _email(state)),
        ),
        materialRoute(
          path: 'email-code',
          builder: (_, state) => EmailCodePage(email: _email(state) ?? ''),
        ),
        materialRoute(
          path: 'sign-in-choice',
          builder: (_, _) => const SignInChoicePage(),
        ),
        materialRoute(
          path: 'password-reset',
          builder: (_, state) => PasswordResetPage(initialEmail: _email(state)),
        ),
        materialRoute(
          path: 'deleted-family',
          builder: (_, _) => Consumer(
            builder: (_, ref, _) {
              final s = ref.watch(sessionStateProvider).value;
              return DeletedFamilyPage(
                account: s is NeedsHousehold ? s.account : null,
              );
            },
          ),
        ),
        materialRoute(path: 'enrol', builder: (_, _) => const EnrolPage()),
        materialRoute(path: 'pair', builder: (_, _) => const PairPage()),
        materialRoute(path: 'mfa', builder: (_, _) => const MfaChallengePage()),
        materialRoute(
          path: 'register',
          builder: (_, _) => Consumer(
            builder: (_, ref, _) {
              final s = ref.watch(sessionStateProvider).value;
              return RegisterDevicePage(
                guardianName: s is NeedsRegistration
                    ? s.guardian.displayName
                    : '',
              );
            },
          ),
        ),
      ],
    ),
    materialRoute(
      path: Routes.welcomeMembers,
      builder: (_, _) => const MembersPage(),
    ),
    materialRoute(
      path: Routes.welcomeFunctions,
      builder: (_, _) => const FunctionsPage(),
    ),
    materialRoute(
      path: Routes.home,
      builder: (_, _) => Consumer(
        builder: (_, ref, _) =>
            RegisterHomePage(register: ref.watch(uiRegisterProvider)),
      ),
    ),
    materialRoute(
      path: Routes.settings,
      builder: (_, _) => const SettingsPage(),
    ),
    materialRoute(
      path: Routes.familyProfile,
      builder: (_, _) => const FamilyPage(),
    ),
    materialRoute(
      path: Routes.settingsMembers,
      builder: (_, _) => const FamilyMembersPage(),
    ),
    for (final group in SettingsGroup.values)
      materialRoute(
        path: group.route,
        // `row`: the row a search result leads to (Routes.settingsRow).
        builder: (_, state) {
          final page = SettingsGroupPage(
            group: group,
            focusRow: state.uri.queryParameters['row'],
          );
          return group == SettingsGroup.personal
              ? Consumer(
                  builder: (_, ref, _) =>
                      ref.watch(settingsAccessProvider) == SettingsAccess.own
                      ? const OwnSettingsPage()
                      : page,
                )
              : page;
        },
      ),
    materialRoute(
      path: Routes.member,
      builder: (_, state) => MemberPage(profileId: state.extra! as String),
    ),
    materialRoute(
      path: Routes.devicePair,
      builder: (_, state) => DevicePairPage(
        initialKind: PairingKind.fromWire(state.uri.queryParameters['kind']),
        initialCode: state.extra is String ? state.extra! as String : null,
      ),
    ),
    materialRoute(
      path: Routes.firstRun,
      builder: (_, _) => Consumer(
        builder: (_, ref, _) {
          final kind = ref.watch(pendingFirstRunProvider).value;
          return kind == null ? const SplashPage() : FirstRunPage(kind: kind);
        },
      ),
    ),
    materialRoute(path: Routes.system, builder: (_, _) => const SystemPage()),
    materialRoute(
      path: Routes.feedTokens,
      builder: (_, _) => const FeedTokensPage(),
    ),
    materialRoute(
      path: Routes.externalCalendars,
      builder: (_, _) => const ExternalCalendarsPage(),
    ),
    materialRoute(
      path: Routes.externalCalendarNew,
      builder: (_, _) => const ExternalCalendarFormPage(),
    ),
    materialRoute(
      path: Routes.externalCalendarEdit,
      builder: (_, state) =>
          ExternalCalendarFormPage(calendar: state.extra as ExternalCalendar?),
    ),
    materialRoute(
      path: Routes.baselines,
      builder: (_, _) => const BaselinePage(),
    ),
    materialRoute(
      path: Routes.birthdayList,
      builder: (_, _) => const BirthdayListPage(),
    ),
    materialRoute(
      path: Routes.reminders,
      builder: (_, _) => const RemindersPage(),
    ),
    materialRoute(
      path: Routes.holidays,
      builder: (_, _) => const HolidaysPage(),
    ),
    materialRoute(
      path: Routes.search,
      builder: (_, state) => SearchPage(
        scope: state.uri.queryParameters['scope'] == 'events'
            ? SearchScope.events
            : SearchScope.all,
      ),
    ),
    // Neuer Termin starts on its tiles (specs/28). A tap on a date heading,
    // a tradition or a chosen template goes straight to the editor.
    materialRoute(
      path: Routes.eventNew,
      builder: (_, state) {
        final args = state.extra as EventEditArgs?;
        return args != null &&
                (args.allDay || args.tradition != null || args.template != null)
            ? EventEditorPage(args: args)
            : EventTemplatePage(args: args);
      },
    ),
    materialRoute(
      path: Routes.eventEdit,
      builder: (_, state) =>
          EventEditorPage(args: state.extra as EventEditArgs?),
    ),
    // A calendar file somebody sent (specs/05 "Sharing one event"): the bytes travel
    // as the extra. Without them (a restored route) there is nothing to show.
    materialRoute(
      path: Routes.eventImport,
      builder: (_, state) =>
          ImportEventPage(bytes: state.extra as Uint8List? ?? Uint8List(0)),
    ),
  ];

  // A module's pages exist only while it is on (ADR-024): the routes are the core's and
  // those of the enabled modules. A switch that changes while the app runs swaps the
  // routing table under the same router, which keeps its navigation, and re-reads the
  // location: a page of a module just switched off goes home ([_offModuleRedirect]).
  RoutingConfig routingFor(List<FamilyModule> modules) => RoutingConfig(
    routes: [...coreRoutes, for (final module in modules) ...module.routes],
    redirect: redirect,
  );
  final routing = ValueNotifier(routingFor(ref.read(enabledModulesProvider)));
  final router = GoRouter.routingConfig(
    routingConfig: routing,
    initialLocation: Routes.splash,
    overridePlatformDefaultLocation: setup.value,
    refreshListenable: refresh,
  );
  // The top match carries the path even when Settings was pushed over home.
  var inSettings = false;
  void closeSettingsOnLeave() {
    final matches = router.routerDelegate.currentConfiguration.matches;
    final now =
        matches.isNotEmpty && isSettingsPath(matches.last.matchedLocation);
    final left = inSettings && !now;
    inSettings = now;
    if (left) ref.read(settingsVisitProvider.notifier).close();
  }

  router.routerDelegate.addListener(closeSettingsOnLeave);
  ref.onDispose(
    () => router.routerDelegate.removeListener(closeSettingsOnLeave),
  );
  ref.listen(enabledModulesProvider, (previous, next) {
    // The settings refresh often; only a different set of modules changes the table.
    if (_sameModules(previous, next)) return;
    _closeOffModulePages(ref, router, next);
    routing.value = routingFor(next);
  });
  return router;
});

/// Closes the pages pushed on top whose module [enabled] no longer holds, with every page
/// above them: re-read under the new table they would be errors. The location underneath
/// is the redirect's ([_offModuleRedirect]).
void _closeOffModulePages(
  Ref ref,
  GoRouter router,
  List<FamilyModule> enabled,
) {
  final on = {for (final m in enabled) m.id};
  final off = [
    for (final m in {...familyModules, ...ref.read(familyModulesProvider)})
      if (!on.contains(m.id)) m,
  ];
  final open = router.routerDelegate.currentConfiguration;
  final pushed = open.matches.whereType<ImperativeRouteMatch>().toList();
  final first = pushed.indexWhere(
    (match) => off.any((m) => routesMatch(m.routes, match.matches.uri.path)),
  );
  if (first < 0) return;
  // Whoever pushed them is told they are closed.
  for (final match in pushed.skip(first)) {
    if (!match.completer.isCompleted) match.completer.complete();
  }
  router.restore(open.remove(pushed[first]));
}

bool _sameModules(List<FamilyModule>? a, List<FamilyModule> b) =>
    a != null &&
    a.length == b.length &&
    [for (var i = 0; i < a.length; i++) a[i].id == b[i].id].every((s) => s);

/// Home, for a page of a module that is off (ADR-024): the page does not exist then, and a
/// link to it, or the page someone had open when the family switched the module off,
/// leads home rather than to an error. Null for every other location (one no page knows
/// goes home through the redirect's last rule).
String? _offModuleRedirect(Ref ref, String path) {
  final enabled = {for (final m in ref.read(enabledModulesProvider)) m.id};
  for (final module in {...familyModules, ...ref.read(familyModulesProvider)}) {
    if (enabled.contains(module.id)) continue;
    if (routesMatch(module.routes, path)) return Routes.home;
  }
  return null;
}

/// Whether [path] is the location of one of [routes] or their children: a `:name`
/// segment stands for any one segment, as in go_router.
@visibleForTesting
bool routesMatch(List<RouteBase> routes, String path, [String parent = '']) {
  final segments = _segments(path);
  for (final route in routes) {
    var full = parent;
    if (route is GoRoute) {
      full = route.path.startsWith('/')
          ? route.path
          : '${parent == '/' ? '' : parent}/${route.path}';
      final pattern = _segments(full);
      if (pattern.length == segments.length &&
          [
            for (var i = 0; i < pattern.length; i++)
              pattern[i].startsWith(':') || pattern[i] == segments[i],
          ].every((s) => s)) {
        return true;
      }
    }
    if (routesMatch(route.routes, path, full)) return true;
  }
  return false;
}

List<String> _segments(String path) => [
  for (final s in path.split('/'))
    if (s.isNotEmpty) s,
];

/// Where an account without a household belongs: the join confirmation of a kept invitation,
/// H0 when an invitation names its confirmed email, else H1. The code entry is open to it, as
/// is the join confirmation of a pending invitation the account chose on H0.
String? _householdRedirect(
  String path,
  Account account,
  bool storedInvite,
  Object? extra,
) {
  final target = storedInvite
      ? Routes.joinInvite
      : account.pendingInvitations.isNotEmpty
      ? Routes.invitePending
      : Routes.newFamily;
  final allowed = switch (path) {
    Routes.joinInvite => storedInvite || extra is PendingInvitation,
    Routes.inviteCode => true,
    Routes.invitePending || Routes.newFamily => !storedInvite,
    _ => false,
  };
  return allowed ? null : target;
}

/// Where an enrolled device goes from a setup screen or the splash: the introduction it owes
/// first, otherwise home. The pairing page stays up while the greeting is shown.
String? _readyRedirect(Ref ref, String path) {
  final owed = ref.read(pendingFirstRunProvider).value;
  if (owed != null) return path == Routes.firstRun ? null : Routes.firstRun;
  if (path == Routes.firstRun) return Routes.home;
  final greeting =
      path == Routes.pair && ref.read(pairingHandoffProvider) != null;
  return (Routes.isSetup(path) && !greeting) || path == Routes.splash
      ? Routes.home
      : null;
}

/// The address a setup page was opened with: handed over as the route's `extra`, so it
/// never appears in a location (and on the web in the browser's history).
String? _email(GoRouterState state) {
  final extra = state.extra;
  return extra is String && extra.isNotEmpty ? extra : null;
}
