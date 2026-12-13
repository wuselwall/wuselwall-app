import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/settings_access.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/settings/ui/setting_labels.dart';
import 'package:wuselwall/features/settings/ui/settings_group_text.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

import '../support/fakes.dart';

/// Records what the page asked for; the rows are the household's effective settings.
class FakeHouseholdSettingsRepository implements HouseholdSettingsRepository {
  FakeHouseholdSettingsRepository(this.rows);

  final List<SettingEntry> rows;
  final sets =
      <({String key, Object? value, String? profileId, String? deviceId})>[];
  final resets = <({String key, String? profileId, String? deviceId})>[];

  @override
  Future<Result<List<SettingEntry>>> all() async => Ok(List.of(rows));

  @override
  Future<Result<void>> set({
    required String? actor,
    required String key,
    required Object? value,
    String? profileId,
    String? deviceId,
  }) async {
    sets.add((
      key: key,
      value: value,
      profileId: profileId,
      deviceId: deviceId,
    ));
    return const Ok(null);
  }

  @override
  Future<Result<void>> reset({
    required String? actor,
    required String key,
    String? profileId,
    String? deviceId,
  }) async {
    resets.add((key: key, profileId: profileId, deviceId: deviceId));
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _de = lookupAppLocalizations(const Locale('de'));
final _en = lookupAppLocalizations(const Locale('en'));

/// The keys `settingText` knows, read from its source: a catalogue key with a title is
/// one the app can show, so it needs a place.
Set<String> _labelledKeys() {
  final source = File('lib/features/settings/ui/setting_labels.dart')
      .readAsStringSync();
  return {
    for (final m in RegExp(
      r"^\s*'([a-z_.]+)' => \(",
      multiLine: true,
    ).allMatches(source))
      m.group(1)!,
  };
}

SettingsEnv _env(
  List<SettingEntry> entries, {
  bool advanced = true,
  DeviceClass? deviceClass = DeviceClass.personal,
  String? acting = 'p1',
  bool notifications = true,
  bool server = false,
}) => SettingsEnv(
  entries: entries,
  advanced: advanced,
  deviceClass: deviceClass,
  deviceId: 'd1',
  acting: acting,
  notificationsAvailable: notifications,
  hasServer: server,
);

SettingEntry _withValue(SettingEntry e, Object? value) => SettingEntry(
  key: e.key,
  scope: e.scope,
  type: e.type,
  constraints: e.constraints,
  selfService: e.selfService,
  defaultValue: e.defaultValue,
  value: value,
  isDefault: false,
);

void main() {
  group('the groups place every setting once', () {
    final placed = placedSettingKeys.toList();

    test('no key sits in two places', () {
      expect(placed.toSet(), hasLength(placed.length));
    });

    test('every labelled key is placed, except those nothing reads', () {
      final labelled = _labelledKeys();
      expect(labelled, isNotEmpty);
      expect(
        labelled.difference(unusedSettingKeys).difference(placed.toSet()),
        isEmpty,
        reason: 'a labelled setting that no group shows',
      );
      expect(
        placed.toSet().difference(labelled),
        isEmpty,
        reason: 'a placed key without a title',
      );
      expect(placed.toSet().intersection(unusedSettingKeys), isEmpty);
    });

    test('every key of the demo catalogue is placed or unused', () {
      final keys = {for (final e in demoSettingCatalogue()) e.key};
      expect(
        keys.difference(unusedSettingKeys).difference(placed.toSet()),
        isEmpty,
      );
    });

    test('the Basic keys are all placed', () {
      expect(basicSettingKeys.difference(placed.toSet()), isEmpty);
    });

    test('a key of a newer server follows its prefix, else lands in Other', () {
      final entries = [
        ...demoSettingCatalogue(),
        for (final key in const ['tasks.future_flag', 'zzz.other'])
          SettingEntry.fromJson({
            'key': key,
            'scope': 'household',
            'type': 'boolean',
            'constraints': const <String, dynamic>{},
            'self_service': false,
            'default_value': false,
            'value': false,
            'is_default': true,
            'profile_id': null,
            'device_id': null,
          }),
      ];
      final env = _env(entries);
      expect(env.unplacedKeys, ['tasks.future_flag', 'zzz.other']);
      final tasks = visibleSections(SettingsGroup.tasks, env).last;
      expect(tasks.id, SettingsSectionId.other);
      expect(tasks.items.map((i) => (i as SettingKey).key), [
        'tasks.future_flag',
      ]);
      final help = visibleSections(SettingsGroup.help, env).last;
      expect(help.id, SettingsSectionId.other);
      expect(help.items.map((i) => (i as SettingKey).key), ['zzz.other']);
      // Basic does not show what it does not know.
      final basic = env.copyWith(advanced: false);
      expect(
        visibleSections(SettingsGroup.tasks, basic).map((s) => s.id),
        isNot(contains(SettingsSectionId.other)),
      );
    });
  });

  group('the holidays follow the country', () {
    /// The demo catalogue in [region], with [changed] keys set by the family.
    List<SettingEntry> inRegion(
      String? region, {
      Map<String, Object?> changed = const {},
    }) => [
      for (final e in demoSettingCatalogue())
        if (e.key == 'household.region')
          _withValue(e, region)
        else if (changed.containsKey(e.key))
          _withValue(e, changed[e.key])
        else
          e,
    ];

    Set<String> basicCelebrations(List<SettingEntry> entries) => {
      for (final s in visibleSections(
        SettingsGroup.celebrations,
        _env(entries, advanced: false),
      ))
        for (final i in s.items)
          if (i is SettingKey) i.key,
    };

    test('Basic shows the seasons, then what Switzerland celebrates', () {
      final sections = visibleSections(
        SettingsGroup.celebrations,
        _env(inRegion('CH-ZH'), advanced: false),
      );
      expect(sections.map((s) => s.id), [
        SettingsSectionId.throughTheYear,
        SettingsSectionId.holidays,
      ]);
      expect(basicCelebrations(inRegion('CH-ZH')), {
        'ambience.season',
        'ambience.easter_western',
        'ambience.national_day',
        'ambience.st_nicholas',
        'ambience.advent',
        'ambience.christmas',
      });
    });

    test('Orthodox Easter is Basic in Greece, Advanced in Switzerland', () {
      expect(
        basicCelebrations(inRegion('GR')),
        containsAll(['ambience.easter_orthodox', 'ambience.national_day']),
      );
      expect(
        basicCelebrations(inRegion('GR')),
        isNot(contains('ambience.st_nicholas')),
      );
      expect(
        basicCelebrations(inRegion('CH-ZH')),
        isNot(contains('ambience.easter_orthodox')),
      );
    });

    test('a holiday the family switched stays in Basic', () {
      expect(
        basicCelebrations(
          inRegion('CH-ZH', changed: {'ambience.new_year': true}),
        ),
        contains('ambience.new_year'),
      );
      expect(
        basicCelebrations(
          inRegion('CH-ZH', changed: {'ambience.advent': 'off'}),
        ),
        contains('ambience.advent'),
      );
    });

    test('without a region Basic shows the seasons and no holiday', () {
      expect(basicCelebrations(inRegion(null)), {'ambience.season'});
    });
  });

  group('what a device shows', () {
    final catalogue = demoSettingCatalogue();

    test(
      'Basic keeps the Basic keys and Delete account on a personal phone',
      () {
        final env = _env(catalogue, advanced: false);
        final shown = [
          for (final g in SettingsGroup.values)
            for (final s in visibleSections(g, env)) ...s.items,
        ];
        final keys = {
          for (final i in shown)
            if (i is SettingKey) i.key,
        };
        expect(keys, basicSettingKeys);
        expect(
          shown.whereType<SettingTileItem>().map((i) => i.tile),
          contains(SettingsTile.deleteAccount),
        );
        // Account and security is whole in Basic: the password and leaving too.
        expect(
          visibleItemCount(SettingsGroup.account, env),
          visibleItemCount(SettingsGroup.account, env.copyWith(advanced: true)),
        );
      },
    );

    test('Account and Notifications are for a personal phone only', () {
      final shared = _env(catalogue, deviceClass: DeviceClass.shared);
      expect(visibleItemCount(SettingsGroup.account, shared), 0);
      expect(visibleItemCount(SettingsGroup.notifications, shared), 0);
    });

    test('Personal needs someone acting', () {
      expect(
        visibleItemCount(SettingsGroup.personal, _env(catalogue, acting: null)),
        0,
      );
      expect(
        visibleGroups(_env(catalogue, acting: null)),
        isNot(contains(SettingsGroup.personal)),
      );
      expect(visibleGroups(_env(catalogue)), contains(SettingsGroup.personal));
    });

    test('Server is Advanced only, and only for a build that chose one', () {
      expect(
        visibleGroups(_env(catalogue, server: true)),
        contains(SettingsGroup.server),
      );
      expect(
        visibleGroups(_env(catalogue)),
        isNot(contains(SettingsGroup.server)),
      );
      expect(
        visibleGroups(_env(catalogue, server: true, advanced: false)),
        isNot(contains(SettingsGroup.server)),
      );
    });

    test('a group the server has no settings for has no tile', () {
      final old = [
        for (final e in catalogue)
          if (!e.key.startsWith('rituals.') &&
              !e.key.startsWith('ambience.') &&
              !e.key.startsWith('meals.wishes'))
            e,
      ];
      final groups = visibleGroups(_env(old));
      expect(groups, isNot(contains(SettingsGroup.rituals)));
      expect(groups, isNot(contains(SettingsGroup.celebrations)));
      expect(groups, contains(SettingsGroup.meals));
    });

    test('before the catalogue arrives only the groups of tiles show', () {
      expect(visibleGroups(_env(const [])), [
        SettingsGroup.personal,
        SettingsGroup.notifications,
        SettingsGroup.family,
        SettingsGroup.calendar,
        SettingsGroup.devices,
        SettingsGroup.account,
        SettingsGroup.help,
      ]);
    });
  });

  group('the group pages', () {
    /// The catalogue as a household that changed nothing sees it, except one customised
    /// row so that the reset action and the "customised" chip are present.
    List<SettingEntry> rowsWithOneCustomised() => [
      for (final e in demoSettingCatalogue())
        if (e.key == 'tasks.points.duty_default')
          SettingEntry.fromJson({
            'key': e.key,
            'scope': 'household',
            'type': 'integer',
            'constraints': e.constraints,
            'self_service': false,
            'default_value': 1,
            'value': 2,
            'is_default': false,
          })
        else
          e,
    ];

    late ProviderContainer container;

    Future<FakeHouseholdSettingsRepository> pumpRoute(
      WidgetTester tester,
      String route, {
      List<SettingEntry>? rows,
      Locale locale = const Locale('en'),
      SettingsView view = SettingsView.advanced,
      DeviceInfo? current,
      String? acting,
    }) async {
      final repo = FakeHouseholdSettingsRepository(
        rows ?? rowsWithOneCustomised(),
      );
      container = await pumpApp(
        tester,
        locale: locale,
        overrides: [
          ...baseOverrides(
            identity: FakeIdentityRepository(current: current ?? device()),
            settingsView: view,
          ),
          householdSettingsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      if (acting != null) {
        container.read(actingProfileProvider.notifier).select(acting);
        container
            .read(settingsVisitProvider.notifier)
            .open(acting, DateTime.now().add(const Duration(minutes: 5)));
      }
      container.read(routerProvider).go(route);
      await tester.pumpAndSettle();
      return repo;
    }

    Finder groupTile(SettingsGroup g) =>
        find.byKey(ValueKey('settings-group-${g.name}'));

    testWidgets('the top page lists the groups with title and subtitle', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settings);
      for (final group in const [
        SettingsGroup.personal,
        SettingsGroup.family,
        SettingsGroup.tasks,
        SettingsGroup.calendar,
        SettingsGroup.meals,
        SettingsGroup.rituals,
        SettingsGroup.celebrations,
        SettingsGroup.kitchen,
        SettingsGroup.devices,
        SettingsGroup.account,
        SettingsGroup.help,
      ]) {
        final tile = groupTile(group);
        await tester.ensureVisible(tile);
        expect(tile, findsOneWidget, reason: group.name);
        expect(
          find.descendant(of: tile, matching: find.text(group.title(_en))),
          findsOneWidget,
        );
        expect(
          find.descendant(of: tile, matching: find.text(group.subtitle(_en))),
          findsOneWidget,
        );
      }
      expect(find.text(_en.signOutDevice), findsOneWidget);
    });

    testWidgets('a group opens its page and Back returns to the top', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settings);
      await tester.tap(groupTile(SettingsGroup.tasks));
      await tester.pumpAndSettle();
      expect(find.text(_en.settingsGroupTasksTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey('setting-tasks.verification_default')),
        findsOneWidget,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(groupTile(SettingsGroup.tasks), findsOneWidget);
    });

    testWidgets('a holiday is a switch that shows what the region does', (
      tester,
    ) async {
      final repo = await pumpRoute(
        tester,
        Routes.settingsCelebrations,
        rows: [
          for (final e in demoSettingCatalogue())
            e.key == 'household.region' ? _withValue(e, 'CH-ZH') : e,
        ],
      );
      Switch switchOf(String key) => tester.widget<Switch>(
        find.descendant(
          of: find.byKey(ValueKey('setting-$key'), skipOffstage: false),
          matching: find.byType(Switch, skipOffstage: false),
        ),
      );
      expect(switchOf('ambience.advent').value, isTrue);
      expect(switchOf('ambience.national_day').value, isTrue);
      expect(switchOf('ambience.easter_orthodox').value, isFalse);
      expect(find.text(_en.settingValueAuto), findsNothing);

      final advent = find.descendant(
        of: find.byKey(const ValueKey('setting-ambience.advent')),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(advent);
      await tester.tap(advent);
      await tester.pumpAndSettle();
      expect(repo.sets.last.key, 'ambience.advent');
      expect(repo.sets.last.value, 'off');
    });

    testWidgets('a group page shows its sections as headings', (tester) async {
      await pumpRoute(tester, Routes.settingsRituals);
      for (final title in [
        _en.settingsSectionTableQuestion,
        _en.settingsSectionWeekReview,
        _en.settingsSectionCountdowns,
      ]) {
        expect(find.text(title, skipOffstage: false), findsWidgets);
      }
    });

    testWidgets("the rituals lead to the family's own table questions", (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settingsRituals);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('family-questions')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Our questions'), findsOneWidget);
    });

    testWidgets('Celebrations has its two sections in Advanced', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settingsCelebrations);
      expect(find.text(_en.settingsSectionHolidays), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(_en.settingsSectionThroughYear),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(_en.settingsSectionThroughYear), findsOneWidget);
    });

    testWidgets('Calendar & school offers its connections in Advanced', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settingsCalendar);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('settings-feeds')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        find.byKey(const ValueKey('settings-external-calendars')),
        findsOneWidget,
      );
    });

    testWidgets('Basic filters a page to its Basic settings', (tester) async {
      await pumpRoute(
        tester,
        Routes.settingsCalendar,
        view: SettingsView.basic,
      );
      expect(
        find.byKey(const ValueKey('setting-calendar.members_edit_own_events')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('setting-calendar.key_default')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('settings-feeds')), findsNothing);
      expect(find.byKey(const ValueKey('settings-more-hint')), findsOneWidget);
    });

    testWidgets('Family holds the profile, region, members and usual week', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settingsFamily, view: SettingsView.basic);
      expect(find.byKey(const ValueKey('settings-family')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('setting-household.region')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('settings-members')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings-baselines')), findsOneWidget);
      // The children's Shopping tab is off for a new family: the way to it stays in Basic.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('setting-household.kid_shopping')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.byKey(const ValueKey('setting-household.kid_shopping')),
        findsOneWidget,
      );
    });

    testWidgets('Devices holds this device and all devices', (tester) async {
      await pumpRoute(tester, Routes.settingsDevices);
      expect(find.text(_en.settingsSectionThisDevice), findsOneWidget);
      expect(find.text(_en.languageTitle), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(_en.settingsSectionAllDevices),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(_en.settingsSectionAllDevices), findsOneWidget);
    });

    testWidgets('Personal holds Wusel and sound', (tester) async {
      await pumpRoute(tester, Routes.settingsPersonal);
      expect(
        find.byKey(const ValueKey('setting-member.wusel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('setting-member.completion_sound')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('setting-notify.morning_summary')),
        findsNothing,
      );
    });

    testWidgets('Notifications holds the phone, then one section per subject', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settingsNotifications);
      expect(find.byKey(const ValueKey('notification-access')), findsOneWidget);
      for (final heading in [
        _en.settingsSectionThisDevice,
        _en.notifySectionMorning,
        _en.notifyKindEvents,
        _en.notifyKindBirthdays,
        _en.settingsGroupShoppingTitle,
      ]) {
        await tester.scrollUntilVisible(
          find.text(heading),
          300,
          scrollable: find.byType(Scrollable).last,
        );
      }
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('setting-notify.birthday_reminder')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
    });

    testWidgets('a shared device with nobody acting has no settings', (
      tester,
    ) async {
      await pumpRoute(
        tester,
        Routes.settings,
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.kid,
        ),
      );
      expect(groupTile(SettingsGroup.personal), findsNothing);
      expect(groupTile(SettingsGroup.family), findsNothing);
    });

    testWidgets('a guardian at a shared device sees Personal and Family', (
      tester,
    ) async {
      await pumpRoute(
        tester,
        Routes.settings,
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.kid,
        ),
        acting: guardianId,
      );
      expect(groupTile(SettingsGroup.personal), findsOneWidget);
      expect(groupTile(SettingsGroup.family), findsOneWidget);
      // The kid home behind it greeted the acting guardian and started the board's timers.
      await unmountApp(tester, container);
    });

    testWidgets('a server without the rituals has no tile for them', (
      tester,
    ) async {
      await pumpRoute(
        tester,
        Routes.settings,
        rows: [
          for (final e in rowsWithOneCustomised())
            if (!e.key.startsWith('rituals.') &&
                !e.key.startsWith('ambience.') &&
                !e.key.startsWith('meals.wishes'))
              e,
        ],
      );
      expect(groupTile(SettingsGroup.meals), findsOneWidget);
      expect(groupTile(SettingsGroup.rituals), findsNothing);
      expect(groupTile(SettingsGroup.celebrations), findsNothing);
    });

    testWidgets('Delete account is reachable in Basic on a personal phone', (
      tester,
    ) async {
      await pumpRoute(tester, Routes.settings, view: SettingsView.basic);
      await tester.tap(groupTile(SettingsGroup.account));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('delete-account')), findsOneWidget);
    });

    testWidgets('no Account group on a shared device', (tester) async {
      await pumpRoute(
        tester,
        Routes.settings,
        view: SettingsView.basic,
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.kid,
        ),
        acting: guardianId,
      );
      expect(groupTile(SettingsGroup.family), findsOneWidget);
      expect(groupTile(SettingsGroup.account), findsNothing);
      await unmountApp(tester, container);
    });

    testWidgets('settings nothing reads yet are not offered', (tester) async {
      await pumpRoute(tester, Routes.settingsDevices);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('setting-device.pixel_shift')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      for (final key in unusedSettingKeys) {
        final title = settingText(_en, key).title;
        expect(find.text(title), findsNothing, reason: key);
      }
    });

    testWidgets('a boolean switch writes its key and value', (tester) async {
      final repo = await pumpRoute(tester, Routes.settingsTasks);
      final row = find.byKey(
        const ValueKey('setting-tasks.verification_default'),
      );
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
      await tester.pumpAndSettle();

      expect(repo.sets, hasLength(1));
      expect(repo.sets.single.key, 'tasks.verification_default');
      expect(repo.sets.single.value, true);
      expect(repo.sets.single.profileId, isNull);
      expect(repo.sets.single.deviceId, isNull);
    });

    testWidgets('a warm meal is two toggles: both on, both off or either', (
      tester,
    ) async {
      final repo = await pumpRoute(tester, Routes.settingsMeals);
      final row = find.byKey(
        const ValueKey('setting-meals.warm_meal.school_day'),
      );
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));
      // No third and fourth choice any more.
      expect(
        find.descendant(of: row, matching: find.text('both')),
        findsNothing,
      );
      expect(
        find.descendant(of: row, matching: find.text('none')),
        findsNothing,
      );
      // The school day starts at dinner: lunch on as well makes both.
      await tester.tap(
        find.descendant(of: row, matching: find.text(l10n.settingValueLunch)),
      );
      await tester.pumpAndSettle();
      expect(repo.sets.last.value, 'both');
      // The fake keeps the stored dinner: turning that off leaves no warm meal.
      await tester.tap(
        find.descendant(of: row, matching: find.text(l10n.settingValueDinner)),
      );
      await tester.pumpAndSettle();
      expect(repo.sets.last.key, 'meals.warm_meal.school_day');
      expect(repo.sets.last.value, 'none');
    });

    testWidgets('the age limit starts at 12, not at its lowest age', (
      tester,
    ) async {
      final repo = await pumpRoute(tester, Routes.settingsRituals);
      final row = find.byKey(
        const ValueKey('setting-rituals.table_question_age_limit'),
      );
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
      await tester.pumpAndSettle();
      expect(repo.sets.single.key, 'rituals.table_question_age_limit');
      expect(repo.sets.single.value, 12);
    });

    testWidgets('a customised row shows its chip and resets', (tester) async {
      final repo = await pumpRoute(tester, Routes.settingsTasks);
      final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));
      expect(find.text(l10n.settingIsCustom), findsOneWidget);

      await tester.tap(find.byTooltip(l10n.settingReset));
      await tester.pumpAndSettle();

      expect(repo.resets.single.key, 'tasks.points.duty_default');
      expect(repo.resets.single.profileId, isNull);
      expect(repo.resets.single.deviceId, isNull);
    });

    testWidgets('builds in German', (tester) async {
      await pumpRoute(tester, Routes.settings, locale: const Locale('de'));
      for (final title in const [
        'Persönlich',
        'Familie',
        'Aufgaben & Belohnungen',
        'Kalender & Schule',
        'Essen',
        'Rituale',
        'Feste & Jahreszeiten',
        'Küchenwand',
        'Geräte',
        'Konto & Sicherheit',
        'Hilfe & Info',
      ]) {
        final tile = find.widgetWithText(ListTile, title);
        await tester.ensureVisible(tile);
        expect(tile, findsOneWidget, reason: title);
      }
      expect(_de.settingsGroupServerTitle, 'Server');
    });
  });
}
