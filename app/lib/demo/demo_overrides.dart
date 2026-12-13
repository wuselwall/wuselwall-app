// The in-memory demo household (ADR-018, decision 4): the docs' screenshots
// (lib/main_demo.dart) and the store app's "Try it without a server" run on these
// overrides. Nothing here talks to a server; nothing is kept.
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;
import 'package:wuselwall/app/theme/appearance.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/config/app_config.dart';
import 'package:wuselwall/core/config/config_providers.dart';
import 'package:wuselwall/core/l10n/app_language.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/demo/demo_birthdays.dart';
import 'package:wuselwall/demo/demo_board.dart';
import 'package:wuselwall/demo/demo_data.dart';
import 'package:wuselwall/demo/demo_event_templates.dart';
import 'package:wuselwall/demo/demo_export.dart';
import 'package:wuselwall/demo/demo_external_calendars.dart';
import 'package:wuselwall/demo/demo_getting_started.dart';
import 'package:wuselwall/demo/demo_invitations.dart';
import 'package:wuselwall/demo/demo_kid.dart';
import 'package:wuselwall/demo/demo_meals.dart';
import 'package:wuselwall/demo/demo_notices.dart';
import 'package:wuselwall/demo/demo_pairing.dart';
import 'package:wuselwall/demo/demo_photos.dart';
import 'package:wuselwall/demo/demo_pocket_money.dart';
import 'package:wuselwall/demo/demo_region.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/demo/demo_rituals.dart';
import 'package:wuselwall/demo/demo_scan.dart';
import 'package:wuselwall/demo/demo_school.dart';
import 'package:wuselwall/demo/demo_services.dart';
import 'package:wuselwall/demo/demo_shortcuts.dart';
import 'package:wuselwall/demo/demo_tasks.dart';
import 'package:wuselwall/demo/demo_trips.dart';
import 'package:wuselwall/features/account/application/account_admin_providers.dart';
import 'package:wuselwall/features/birthdays/data/birthday_list_repository.dart';
import 'package:wuselwall/features/board/data/board_repository.dart';
import 'package:wuselwall/features/board/ui/board_idle.dart';
import 'package:wuselwall/features/calendar/application/event_import_providers.dart';
import 'package:wuselwall/features/calendar/data/calendar_repository.dart';
import 'package:wuselwall/features/calendar/data/event_templates_repository.dart';
import 'package:wuselwall/features/calendar/data/external_calendars_repository.dart';
import 'package:wuselwall/features/household/data/functions_choice_store.dart';
import 'package:wuselwall/features/household/data/household_leave_repository.dart';
import 'package:wuselwall/features/household/data/household_onboarding_repository.dart';
import 'package:wuselwall/features/household/data/new_family_draft_store.dart';
import 'package:wuselwall/features/identity/application/first_run.dart';
import 'package:wuselwall/features/identity/data/identity_repository.dart';
import 'package:wuselwall/features/identity/data/pairing_repository.dart';
import 'package:wuselwall/features/identity/data/step_up_repository.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/invitations/application/invitation_providers.dart';
import 'package:wuselwall/features/invitations/data/invitation_repository.dart';
import 'package:wuselwall/features/meals/data/meals_repository.dart';
import 'package:wuselwall/features/photos/data/photos_repository.dart';
import 'package:wuselwall/features/pocket_money/data/goal_celebration_store.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/region/data/holidays_repository.dart';
import 'package:wuselwall/features/region/data/region_repository.dart';
import 'package:wuselwall/features/rituals/data/rituals_repository.dart';
import 'package:wuselwall/features/school/data/scan_repository.dart';
import 'package:wuselwall/features/school/data/school_repository.dart';
import 'package:wuselwall/features/school/ui/timetable_scan.dart';
import 'package:wuselwall/features/services/data/services_repository.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/data/household_export_repository.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/shopping/data/shopping_mode_store.dart';
import 'package:wuselwall/features/shopping/data/shopping_repository.dart';
import 'package:wuselwall/features/shortcuts/data/shortcut_repository.dart';
import 'package:wuselwall/features/tasks/data/kid_badges_repository.dart';
import 'package:wuselwall/features/tasks/data/tasks_repository.dart';
import 'package:wuselwall/features/today/data/getting_started_repository.dart';
import 'package:wuselwall/features/today/data/notices_repository.dart';
import 'package:wuselwall/features/trips/data/trips_repository.dart';

class _Day extends NightNotifier {
  @override
  bool build() => false;
}

DeviceInfo? _device(String scenario) => switch (scenario) {
  'setup' || 'newfamily' => null,
  'kid' || 'kidshopping' => DeviceInfo(
    deviceId: 'd-2',
    householdId: 'h1',
    label: DemoData.kidsTablet,
    deviceClass: DeviceClass.shared,
    register: UiRegister.kid,
    profileId: null,
    revoked: false,
    guardianVerifiedUntil: null,
  ),
  'kiosk' => DeviceInfo(
    deviceId: 'd-3',
    householdId: 'h1',
    label: DemoData.kitchenWall,
    deviceClass: DeviceClass.kiosk,
    register: UiRegister.kiosk,
    profileId: null,
    revoked: false,
    guardianVerifiedUntil: null,
  ),
  // The tablet for everyone: the adult register, and whoever taps their name.
  'tablet' => DeviceInfo(
    deviceId: 'd-4',
    householdId: 'h1',
    label: DemoData.kidsTablet,
    deviceClass: DeviceClass.shared,
    register: UiRegister.adult,
    profileId: null,
    revoked: false,
    guardianVerifiedUntil: null,
  ),
  _ => DeviceInfo(
    deviceId: 'd-1',
    householdId: 'h1',
    label: DemoData.papaPhone,
    deviceClass: DeviceClass.personal,
    register: UiRegister.adult,
    profileId: DemoData.papa,
    revoked: false,
    guardianVerifiedUntil: null,
  ),
};

/// Every repository and session provider replaced by its in-memory demo.
/// [scenario]: setup | newfamily (signed in, no family yet) | adult | kid | kidshopping (kid,
/// with the shopping list for children switched on) | tablet (the tablet for everyone) |
/// kiosk. Adult variants for the docs: noschool (no school yet), soloparent (TOTP
/// warning). [kidShopping] and [kidCalendar] set the family's two switches for children
/// in any scenario; null keeps the scenario's own. [pocketMoney] switches pocket money on
/// (off by default, as for every family). [photos] switches the photos on, with a
/// connected source and a trip the family is just back from (specs/32); [slideshow]
/// starts the family display with the slideshow up. [functionsOwed]: the family was just created
/// on this device, so the choice of its functions comes first (specs/20). The family's
/// names follow the device's language, as the app's own text does.
List<Override> demoOverrides({
  String scenario = 'adult',
  bool? kidShopping,
  bool? kidCalendar,
  bool? pocketMoney,
  bool? photos,
  bool slideshow = false,
  bool functionsOwed = false,
  List<Locale>? locales,
  AppConfig? config,
  AppearanceStore? appearance,
  AppLanguageStore? language,
  SettingsViewStore? settingsView,
  NightNotifier Function()? night,
}) {
  DemoData.useLanguageOf(locales ?? PlatformDispatcher.instance.locales);
  return _overrides(
    scenario,
    kidShopping: kidShopping ?? scenario == 'kidshopping',
    kidCalendar: kidCalendar ?? true,
    pocketMoney: pocketMoney ?? false,
    photos: photos ?? false,
    slideshow: slideshow,
    functionsOwed: functionsOwed,
    config: config,
    appearance: appearance,
    language: language,
    settingsView: settingsView,
    night: night,
  );
}

List<Override> _overrides(
  String scenario, {
  required bool kidShopping,
  required bool kidCalendar,
  required bool pocketMoney,
  required bool photos,
  required bool slideshow,
  required bool functionsOwed,
  AppConfig? config,
  AppearanceStore? appearance,
  AppLanguageStore? language,
  SettingsViewStore? settingsView,
  NightNotifier Function()? night,
}) => [
  appConfigProvider.overrideWithValue(
    config ??
        const AppConfig(
          environment: 'demo',
          supabaseUrl: 'http://demo.invalid',
          supabasePublishableKey: 'demo',
        ),
  ),
  appVersionProvider.overrideWith((ref) async => 'demo'),
  authStateProvider.overrideWith((ref) => const Stream<AuthState>.empty()),
  sessionUserIdProvider.overrideWithValue(
    scenario == 'setup' ? null : 'demo-user',
  ),
  newFamilyDraftStoreProvider.overrideWithValue(_DemoDraftStore()),
  functionsChoiceStoreProvider.overrideWithValue(
    MemoryFunctionsChoiceStore(owed: functionsOwed),
  ),
  stepUpRepositoryProvider.overrideWithValue(const DemoStepUpRepository()),
  identityRepositoryProvider.overrideWithValue(
    DemoIdentityRepository(
      device: _device(scenario),
      members: scenario == 'soloparent'
          ? DemoData.members
                .where((m) => !m.isGuardian || m.id == DemoData.papa)
                .toList()
          : null,
    ),
  ),
  pairingRepositoryProvider.overrideWithValue(DemoPairingRepository()),
  invitationRepositoryProvider.overrideWithValue(DemoInvitationRepository()),
  invitationStoreProvider.overrideWithValue(DemoInvitationStore()),
  // The demo shows the share sheet's text in place; nothing is handed to the platform.
  inviteSharerProvider.overrideWithValue((_) async {}),
  // The screenshots show the wall display without its one-time checklist.
  pendingFirstRunProvider.overrideWith((ref) async => null),
  householdOnboardingRepositoryProvider.overrideWithValue(
    DemoHouseholdOnboardingRepository(hasHousehold: scenario != 'newfamily'),
  ),
  householdLeaveRepositoryProvider.overrideWithValue(
    DemoHouseholdLeaveRepository(),
  ),
  accountAdminRepositoryProvider.overrideWithValue(
    DemoAccountAdminRepository(),
  ),
  shoppingRepositoryProvider.overrideWithValue(DemoShoppingRepository()),
  // The shots and the first look start at home; the docs go to the store themselves.
  shoppingModeStoreProvider.overrideWithValue(MemoryShoppingModeStore()),
  householdSettingsRepositoryProvider.overrideWithValue(
    DemoHouseholdSettingsRepository(
      kidShopping: kidShopping,
      kidCalendar: kidCalendar,
      pocketMoney: pocketMoney,
      photos: photos,
    ),
  ),
  householdExportRepositoryProvider.overrideWithValue(
    DemoHouseholdExportRepository(),
  ),
  boardRepositoryProvider.overrideWithValue(DemoBoardRepository()),
  schoolRepositoryProvider.overrideWithValue(
    DemoSchoolRepository(empty: scenario == 'noschool'),
  ),
  holidaysRepositoryProvider.overrideWithValue(
    DemoHolidaysRepository(DemoSchoolRepository(empty: scenario == 'noschool')),
  ),
  scanRepositoryProvider.overrideWithValue(const DemoScanRepository()),
  // No camera and no files in the demo: picking a timetable gives a stand-in sheet,
  // which the demo's scan reads as a kindergarten's week (demo_scan.dart).
  imagePickerProvider.overrideWithValue(demoPickImage),
  filePickerProvider.overrideWithValue(demoPickFile),
  calendarFilePickerProvider.overrideWithValue(() async => null),
  regionRepositoryProvider.overrideWithValue(DemoRegionRepository()),
  mealsRepositoryProvider.overrideWithValue(DemoMealsRepository()),
  calendarRepositoryProvider.overrideWithValue(DemoCalendarRepository()),
  eventTemplatesRepositoryProvider.overrideWithValue(
    DemoEventTemplatesRepository(),
  ),
  birthdayListRepositoryProvider.overrideWithValue(
    DemoBirthdayListRepository(),
  ),
  externalCalendarsRepositoryProvider.overrideWithValue(
    DemoExternalCalendarsRepository(),
  ),
  tasksRepositoryProvider.overrideWithValue(DemoTasksRepository()),
  shortcutRepositoryProvider.overrideWithValue(DemoShortcutRepository()),
  gettingStartedRepositoryProvider.overrideWithValue(
    DemoGettingStartedRepository(),
  ),
  noticesRepositoryProvider.overrideWithValue(
    DemoNoticesRepository(pocketMoney: pocketMoney),
  ),
  pocketMoneyRepositoryProvider.overrideWithValue(DemoPocketMoneyRepository()),
  goalCelebrationStoreProvider.overrideWithValue(MemoryGoalCelebrationStore()),
  kidBadgesRepositoryProvider.overrideWithValue(DemoKidBadgesRepository()),
  ritualsRepositoryProvider.overrideWithValue(DemoRitualsRepository()),
  tripsRepositoryProvider.overrideWithValue(
    DemoTripsRepository(recentTrip: photos),
  ),
  // Painted pictures only; the source is connected whenever the module is on.
  photosRepositoryProvider.overrideWithValue(DemoPhotosRepository()),
  if (slideshow)
    boardIdleTimingProvider.overrideWithValue(
      const BoardIdleTiming(startCovered: true),
    ),
  servicesRepositoryProvider.overrideWithValue(DemoServicesRepository()),
  householdInvalidationsProvider.overrideWith(
    (ref, id) => const Stream<Invalidation>.empty(),
  ),
  nightProvider.overrideWith(night ?? _Day.new),
  // The screenshots take both themes from the browser's colour scheme.
  appearanceStoreProvider.overrideWithValue(
    appearance ?? MemoryAppearanceStore(),
  ),
  // The screenshots take their language from the browser.
  appLanguageStoreProvider.overrideWithValue(
    language ?? MemoryAppLanguageStore(),
  ),
  // Basic, as on a new device; the screenshots switch to Advanced where they need it.
  settingsViewStoreProvider.overrideWithValue(
    settingsView ?? MemorySettingsViewStore(),
  ),
];

/// The demo never writes the real local onboarding draft.
class _DemoDraftStore extends NewFamilyDraftStore {
  NewFamilyDraft? _draft;
  @override
  Future<NewFamilyDraft?> read(String server, String userId) async => _draft;
  @override
  Future<void> save(String server, String userId, NewFamilyDraft draft) async {
    _draft = draft;
  }

  @override
  Future<void> clear(String server, String userId) async {
    _draft = null;
  }
}
