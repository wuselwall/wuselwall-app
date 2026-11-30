import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/demo/demo_repositories.dart';
import 'package:wuselwall/features/region/data/holidays_repository.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';
import 'package:wuselwall/features/region/domain/region_models.dart';
import 'package:wuselwall/features/region/ui/holidays_page.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/settings/data/household_settings_repository.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';

import '../support/fake_region.dart';
import '../support/fake_school.dart';
import '../support/fakes.dart';

// The family's Ferien are core (ADR-024): their page under Einstellungen lists, adds,
// changes, removes and imports them whatever is switched off; a holiday can be given to a
// school only while a module offers schools.

final _de = lookupAppLocalizations(const Locale('de'));

/// The demo's catalogue with `household.region` set to [region] (none: not set).
class _Settings implements HouseholdSettingsRepository {
  _Settings({this.region});

  final String? region;

  @override
  Future<Result<List<SettingEntry>>> all() async => Ok([
    for (final e in demoSettingCatalogue())
      if (e.key == 'household.region')
        SettingEntry(
          key: e.key,
          scope: e.scope,
          type: e.type,
          constraints: e.constraints,
          selfService: e.selfService,
          defaultValue: null,
          value: region,
          isDefault: region == null,
        )
      else
        e,
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _herbst = HolidayRecord(
  id: 'h-herbst',
  name: 'Herbstferien',
  startsOn: DateTime(2026, 10, 19),
  endsOn: DateTime(2026, 10, 31),
);

final _schoolDay = HolidayRecord(
  id: 'h-school',
  schoolId: 'school-1',
  name: 'Schulfest',
  startsOn: DateTime(2026, 6, 12),
  endsOn: DateTime(2026, 6, 12),
  kind: 'closure_day',
);

Future<ProviderContainer> _page(
  WidgetTester t, {
  required Map<String, bool> switches,
  String? region = 'CH-ZH',
  FakeRegionRepository? regions,
  List<Override> extra = const [],
}) async {
  final container = await pumpApp(
    t,
    school: FakeSchoolRepository(
      data: referenceSchoolData(
        withTimetable: false,
        holidays: [_schoolDay, _herbst],
      ),
    ),
    region: regions ?? FakeRegionRepository(),
    overrides: [
      ...baseOverrides(identity: FakeIdentityRepository(current: device())),
      householdSettingsRepositoryProvider.overrideWithValue(
        _Settings(region: region),
      ),
      moduleSwitchesProvider.overrideWithValue(switches),
      ...extra,
    ],
  );
  container.read(routerProvider).go(Routes.holidays);
  await t.pumpAndSettle();
  return container;
}

FakeHolidaysRepository _holidays(ProviderContainer c) =>
    c.read(holidaysRepositoryProvider) as FakeHolidaysRepository;

Future<void> _save(WidgetTester t) async {
  await t.tap(find.widgetWithText(FilledButton, _de.save));
  await t.pumpAndSettle();
}

void main() {
  group('with the Stundenplan off', () {
    const off = {'school': false};

    testWidgets('lists every holiday of the family', (t) async {
      await _page(t, switches: off);
      expect(find.byType(HolidaysPage), findsOneWidget);
      expect(find.text(_de.schoolHolidays), findsOneWidget);
      expect(find.text('Herbstferien'), findsOneWidget);
      // A school's own day stays, without naming the hidden school.
      expect(find.text('Schulfest'), findsOneWidget);
      expect(find.textContaining('Grundschule'), findsNothing);
    });

    testWidgets(
      'a new holiday is the whole family\'s, with no school to choose',
      (t) async {
        final c = await _page(t, switches: off);
        await t.tap(find.byTooltip(_de.schoolAddHoliday));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('holiday-school')), findsNothing);
        await t.enterText(find.byType(TextField), 'Brückentag');
        await _save(t);

        final saved = _holidays(c).saves.single;
        expect(saved.id, isEmpty);
        expect(saved.schoolId, isNull);
        expect(saved.name, 'Brückentag');
        expect(find.text('Brückentag'), findsOneWidget);
        expect(find.text(_de.schoolSaved), findsOneWidget);
      },
    );

    testWidgets('a holiday is changed and keeps its school', (t) async {
      final c = await _page(t, switches: off);
      await t.tap(find.text('Schulfest'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('holiday-school')), findsNothing);
      await t.enterText(find.byType(TextField), 'Sommerfest');
      await _save(t);

      final saved = _holidays(c).saves.single;
      expect(saved.id, 'h-school');
      expect(saved.schoolId, 'school-1');
      expect(saved.kind, 'closure_day');
      expect(saved.startsOn, DateTime(2026, 6, 12));
      expect(find.text('Sommerfest'), findsOneWidget);
      expect(find.text('Schulfest'), findsNothing);
    });

    testWidgets('a holiday is removed', (t) async {
      final c = await _page(t, switches: off);
      await t.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Herbstferien'),
          matching: find.byTooltip(_de.delete),
        ),
      );
      await t.pumpAndSettle();
      expect(_holidays(c).deletes, ['h-herbst']);
      expect(find.text('Herbstferien'), findsNothing);
    });

    testWidgets('the import takes the family\'s region, for the whole family', (
      t,
    ) async {
      final regions = FakeRegionRepository(
        status: FeedStatus(country: 'CH', fetchedAt: DateTime.now()),
      );
      await _page(t, switches: off, regions: regions);
      await t.tap(find.text(_de.regionImportAction));
      await t.pumpAndSettle();
      expect(regions.previews.single.schoolId, isNull);
      expect(regions.previews.single.region, 'CH-ZH');

      await t.tap(find.text(_de.regionImportButton));
      await t.pumpAndSettle();
      expect(regions.imports.single.schoolId, isNull);
      expect(regions.imports.single.feedIds, ['feed-herbst']);
      expect(find.text(_de.regionImportDone(1)), findsOneWidget);
    });

    testWidgets(
      'without the family\'s region the import says where to set it',
      (t) async {
        await _page(t, switches: off, region: null);
        final button = t.widget<OutlinedButton>(
          find.ancestor(
            of: find.text(_de.regionImportAction),
            matching: find.byWidgetPredicate((w) => w is OutlinedButton),
          ),
        );
        expect(button.onPressed, isNull);
        expect(
          find.text(_de.holidaysImportNeedsHouseholdRegion),
          findsOneWidget,
        );
      },
    );

    testWidgets('a server that cannot import for the family offers no import', (
      t,
    ) async {
      await _page(
        t,
        switches: off,
        extra: [
          serverSupportsProvider(featureHouseholdHolidays)
              .overrideWithValue(false),
        ],
      );
      expect(find.text(_de.regionImportAction), findsNothing);
      expect(find.text('Herbstferien'), findsOneWidget);
      expect(find.byTooltip(_de.schoolAddHoliday), findsOneWidget);
    });
  });

  group('with the Stundenplan on', () {
    testWidgets(
      'a school\'s holiday names it, and a new one can be given to it',
      (t) async {
        final c = await _page(t, switches: const {});
        expect(
          find.textContaining(_de.schoolsUiSchoolOf('Grundschule Lindenhof')),
          findsOneWidget,
        );
        // The Stundenplan's copy of the holidays, kept open as its pages would.
        final school = c.listen(schoolDataProvider, (_, _) {});
        addTearDown(school.close);
        await t.pumpAndSettle();
        expect(school.read().value!.holidays, hasLength(2));

        await t.tap(find.byTooltip(_de.schoolAddHoliday));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField), 'Projektwoche');
        await t.tap(find.byKey(const ValueKey('holiday-school')));
        await t.pumpAndSettle();
        expect(find.text(_de.settingValueWholeFamily), findsWidgets);
        await t.tap(find.text('Grundschule Lindenhof').last);
        await t.pumpAndSettle();
        await _save(t);

        expect(_holidays(c).saves.single.schoolId, 'school-1');
        // Both readers of the holidays have the new one at once.
        expect(find.text('Projektwoche'), findsOneWidget);
        expect(
          school.read().value!.holidays.map((h) => h.name),
          contains('Projektwoche'),
        );
      },
    );
  });
}
