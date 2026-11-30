import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/application/calendar_slots.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_templates.dart';
import 'package:wuselwall/features/calendar/ui/calendar_board.dart';
import 'package:wuselwall/features/calendar/ui/calendar_layout.dart';
import 'package:wuselwall/features/calendar/ui/event_edit_args.dart';
import 'package:wuselwall/features/calendar/ui/event_editor_page.dart';
import 'package:wuselwall/features/calendar/ui/event_template_page.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';
import 'package:wuselwall/features/trips/domain/trip_models.dart';
import 'package:wuselwall/features/trips/ui/trip_page.dart';
import 'package:wuselwall/l10n/generated/app_localizations_de.dart';

import 'support/fake_school.dart';
import 'support/fake_trips.dart';
import 'support/fakes.dart';

// The calendar shell reads its slots (ADR-024, issue #333): the trips, the Stundenplan and
// the rituals put their parts into the calendar, and each part leaves with its module. The
// holidays are core: the month view keeps its Ferien whatever is switched off. Test data
// only.

final _de = AppLocalizationsDe();

/// Today, because the calendar opens on the day of the device's own clock.
final _today = DateUtils.dateOnly(DateTime.now());
final _now = DateTime(_today.year, _today.month, _today.day, 9, 30);

final _trip = Trip(
  id: 't1',
  title: 'Sardinien',
  stage: TripStage.fixed,
  startsOn: DateTime(_today.year, _today.month, _today.day + 10),
  endsOn: DateTime(_today.year, _today.month, _today.day + 17),
);

Occurrence _occurrence(String title, {String? tripId}) => Occurrence(
  id: '$title|${isoDate(_today)}',
  eventId: 'e-$title',
  calendarId: 'cal',
  title: title,
  kind: EventKind.appointment,
  status: EventStatus.confirmed,
  importance: Importance.normal,
  allDay: true,
  start: _today,
  end: DateTime(_today.year, _today.month, _today.day + 1),
  localStartDate: _today,
  localEndDate: _today,
  tripId: tripId,
);

CalendarEvent _event(String title, {String? tripId}) => CalendarEvent(
  id: 'e-$title',
  title: title,
  kind: EventKind.appointment,
  isAllDay: true,
  startDate: _today,
  endDate: _today,
  tripId: tripId,
);

/// Ferien around today, so the month in view has its band.
final _ferien = HolidayRecord(
  id: 'h-1',
  name: 'Herbstferien',
  startsOn: DateTime(_today.year, _today.month, _today.day - 1),
  endsOn: DateTime(_today.year, _today.month, _today.day + 1),
);

/// The month view, chosen by hand: the viewport never replaces it.
class _Month extends CalendarViewNotifier {
  @override
  CalendarView build() =>
      CalendarView(mode: CalendarMode.month, anchor: _today);

  @override
  void setResponsiveMode(CalendarMode mode) {}
}

/// The modules the app has, less [without], plus [extra].
List<FamilyModule> _modules({
  Set<String> without = const {},
  List<FamilyModule> extra = const [],
}) => [
  for (final m in familyModules)
    if (!without.contains(m.id)) m,
  ...extra,
];

final _allIds = {for (final m in familyModules) m.id};

Future<ProviderContainer> _calendar(
  WidgetTester t, {
  Set<String> without = const {},
  List<FamilyModule> extra = const [],
  List<Occurrence> items = const [],
  Map<String, CalendarEvent> events = const {},
  bool month = false,
  ({String id, DateTime from})? child,
  Size size = const Size(1000, 1800),
}) async {
  final container = await pumpApp(
    t,
    size: size,
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device()),
        trips: FakeTripsRepository(trips: [_trip]),
        now: _now,
      ),
      familyModulesProvider.overrideWithValue(
        _modules(without: without, extra: extra),
      ),
      if (month) calendarViewProvider.overrideWith(_Month.new),
      if (child != null) childCalendarProvider.overrideWithValue(child),
    ],
    calendar: FakeCalendarRepository(items, events),
    school: FakeSchoolRepository(
      data: referenceSchoolData(holidays: [_ferien]),
    ),
  );
  await openTab(t, _de.calendarTitle);
  return container;
}

Future<void> _tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

Future<void> _newEventPage(WidgetTester t) =>
    _tap(t, find.widgetWithText(FloatingActionButton, _de.calendarNewEvent));

/// *Neuer Termin* → *Ohne Vorlage*: the editor of a new event.
Future<void> _editor(WidgetTester t) async {
  await _newEventPage(t);
  await _tap(t, find.byKey(const ValueKey('event-template-blank')));
  expect(find.byType(EventEditorPage), findsOneWidget);
}

Uint8List _file(int events) {
  final year = _today.year + 1;
  return Uint8List.fromList(
    utf8.encode(
      [
        'BEGIN:VCALENDAR',
        'VERSION:2.0',
        for (var i = 0; i < events; i++) ...[
          'BEGIN:VEVENT',
          'UID:e$i@example.org',
          'SUMMARY:Termin $i',
          'DTSTART;VALUE=DATE:${year}012${i + 1}',
          'DTEND;VALUE=DATE:${year}012${i + 2}',
          'END:VEVENT',
        ],
        'END:VCALENDAR',
        '',
      ].join('\r\n'),
    ),
  );
}

Future<void> _import(WidgetTester t, ProviderContainer c, int events) async {
  unawaited(
    c.read(routerProvider).push(Routes.eventImport, extra: _file(events)),
  );
  await t.pumpAndSettle();
}

Finder _key(String key) => find.byKey(ValueKey(key), skipOffstage: false);

final _tripsFab = _key('calendar-trips');
final _tripTile = _key('event-template-trip');
final _packTile = _key('event-template-pack-item');
final _schoolHeading = find.text(_de.eventTemplatesSchool, skipOffstage: false);
final _countdown = _key('event-countdown');
final _tradition = _key('event-tradition');
final _picture = find.text(_de.eventIconLabel, skipOffstage: false);
final _toTrip = _key('import-event-to-trip');
final _ferienBand = _key('month-ferien-band');
final _traditionFab = _key('calendar-new-tradition');
final _traditionTile = _key('event-template-tradition');

/// The room the week's grid leaves free under its last hour for the buttons.
double _clearance(WidgetTester t) =>
    t.widget<CalendarBoard>(find.byType(CalendarBoard)).bottomClearance;

/// What each module shows in the calendar, checked on one family at a time.
Future<void> _expectTrips(
  WidgetTester t, {
  required bool on,
  required Set<String> without,
}) async {
  final c = await _calendar(
    t,
    without: without,
    items: [_occurrence('Sardinien', tripId: 't1')],
    events: {'e-Sardinien': _event('Sardinien', tripId: 't1')},
  );
  expect(_tripsFab, on ? findsOneWidget : findsNothing);
  // The trip's appointment opens the trip, or the editor's read-only note.
  await _tap(t, find.text('Sardinien').first);
  expect(find.byType(TripPage), on ? findsOneWidget : findsNothing);
  if (!on) {
    expect(_key('trip-event-notice'), findsOneWidget);
    expect(_key('trip-event-open'), findsNothing);
  }
  c.read(routerProvider).pop();
  await t.pumpAndSettle();
  await _newEventPage(t);
  expect(_tripTile, on ? findsOneWidget : findsNothing);
  c.read(routerProvider).pop();
  await t.pumpAndSettle();
  await _import(t, c, 2);
  expect(find.text(_de.tripImportSeveral), on ? findsOneWidget : findsNothing);
  expect(find.text(_de.eventImportSeveral), on ? findsNothing : findsOneWidget);
  expect(_toTrip, on ? findsOneWidget : findsNothing);
  expect(t.takeException(), isNull);
}

void main() {
  group('with every module on', () {
    testWidgets('the trips: the button, the trip, the tile, the file', (
      t,
    ) async {
      await _expectTrips(t, on: true, without: const {});
    });

    testWidgets('the editor of a trip\'s appointment offers the trip', (
      t,
    ) async {
      final c = await _calendar(
        t,
        events: {'e-Sardinien': _event('Sardinien', tripId: 't1')},
      );
      unawaited(
        c
            .read(routerProvider)
            .push(Routes.eventEdit, extra: _editArgs('e-Sardinien')),
      );
      await t.pumpAndSettle();
      expect(_key('trip-event-notice'), findsOneWidget);
      expect(_key('trip-event-open'), findsOneWidget);
    });

    testWidgets('a calendar file of one event can go into a trip', (t) async {
      final c = await _calendar(t);
      await _import(t, c, 1);
      expect(_key('import-event-save'), findsOneWidget);
      expect(_toTrip, findsOneWidget);
    });

    testWidgets('the school section of Neuer Termin', (t) async {
      await _calendar(t);
      await _newEventPage(t);
      expect(_schoolHeading, findsOneWidget);
      expect(_packTile, findsOneWidget);
      for (final s in EventStarter.schoolOnes) {
        expect(_key('event-template-builtin-${s.name}'), findsOneWidget);
      }
    });

    testWidgets('the rituals\' fields after the picture', (t) async {
      await _calendar(t);
      await _editor(t);
      expect(_picture, findsOneWidget);
      expect(_countdown, findsOneWidget);
      expect(_tradition, findsOneWidget);
      expect(
        t.getTopLeft(_countdown).dy,
        greaterThan(t.getTopLeft(_picture).dy),
      );
    });

    testWidgets('the month view marks the Ferien', (t) async {
      await _calendar(t, month: true);
      expect(_ferienBand, findsWidgets);
    });

    testWidgets(
      'the rituals: a new tradition, as a button and as the first tile',
      (t) async {
        await _calendar(t);
        expect(_traditionFab, findsOneWidget);
        final newEvent = find.widgetWithText(
          FloatingActionButton,
          _de.calendarNewEvent,
        );
        // Between the trips' button and "Neuer Termin", as before.
        expect(
          t.getTopLeft(_traditionFab).dy,
          greaterThan(t.getTopLeft(_tripsFab).dy),
        );
        expect(
          t.getTopLeft(_traditionFab).dy,
          lessThan(t.getTopLeft(newEvent).dy),
        );
        expect(_clearance(t), calendarFabClearance(smallButtons: true));
        await _newEventPage(t);
        expect(_traditionTile, findsOneWidget);
        // After the blank tile, before the built-in starters.
        final first = _key(
          'event-template-builtin-${EventStarter.general.first.name}',
        );
        expect(
          t.getTopLeft(_traditionTile).dy,
          greaterThanOrEqualTo(t.getTopLeft(_key('event-template-blank')).dy),
        );
        expect(
          t.getTopLeft(_traditionTile).dy * 10000 +
              t.getTopLeft(_traditionTile).dx,
          lessThan(t.getTopLeft(first).dy * 10000 + t.getTopLeft(first).dx),
        );
      },
    );

    testWidgets('a child\'s calendar keeps its one button', (t) async {
      await _calendar(t, child: (id: kidId, from: _today));
      expect(_tripsFab, findsNothing);
      expect(
        find.widgetWithText(FloatingActionButton, _de.calendarNewEvent),
        findsOneWidget,
      );
    });
  });

  group('with one module left out', () {
    testWidgets('trips: no button, the editor\'s note, no tile, no trip', (
      t,
    ) async {
      await _expectTrips(t, on: false, without: const {'trips'});
    });

    testWidgets('school: no school section, the rest of Neuer Termin stays', (
      t,
    ) async {
      await _calendar(t, without: const {'school'});
      await _newEventPage(t);
      expect(_schoolHeading, findsNothing);
      expect(_packTile, findsNothing);
      for (final s in EventStarter.schoolOnes) {
        expect(_key('event-template-builtin-${s.name}'), findsNothing);
      }
      expect(_key('event-template-blank'), findsOneWidget);
      for (final s in EventStarter.general) {
        expect(_key('event-template-builtin-${s.name}'), findsOneWidget);
      }
      expect(_tripTile, findsOneWidget);
    });

    testWidgets('school: the month view keeps the Ferien, which are core', (
      t,
    ) async {
      await _calendar(t, without: const {'school'}, month: true);
      expect(_ferienBand, findsWidgets);
      expect(find.text('Herbstferien'), findsWidgets);
    });

    testWidgets('rituals: no tradition button and no tradition tile', (
      t,
    ) async {
      await _calendar(t, without: const {'rituals'});
      expect(_traditionFab, findsNothing);
      // The trips' button still floats: the room for one small button stays.
      expect(_tripsFab, findsOneWidget);
      expect(_clearance(t), calendarFabClearance(smallButtons: true));
      await _newEventPage(t);
      expect(_traditionTile, findsNothing);
      expect(_key('event-template-blank'), findsOneWidget);
    });

    testWidgets('rituals: no countdown, no tradition, the picture stays', (
      t,
    ) async {
      await _calendar(t, without: const {'rituals'});
      await _editor(t);
      expect(_countdown, findsNothing);
      expect(_tradition, findsNothing);
      expect(_picture, findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, _de.save, skipOffstage: false),
        findsOneWidget,
      );
    });
  });

  group('with every module off', () {
    testWidgets('the calendar, Neuer Termin and the editor still work', (
      t,
    ) async {
      await _calendar(t, without: _allIds);
      expect(_tripsFab, findsNothing);
      expect(_traditionFab, findsNothing);
      // Only "Neuer Termin" floats: the grid keeps no room for a small button.
      expect(_clearance(t), calendarFabClearance(smallButtons: false));
      await _newEventPage(t);
      expect(_traditionTile, findsNothing);
      expect(find.byType(EventTemplatePage), findsOneWidget);
      expect(_schoolHeading, findsNothing);
      expect(_tripTile, findsNothing);
      expect(_key('event-template-blank'), findsOneWidget);
      await _tap(t, find.byKey(const ValueKey('event-template-blank')));
      expect(find.byType(EventEditorPage), findsOneWidget);
      expect(_picture, findsOneWidget);
      expect(_countdown, findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('the month view still shows the Ferien', (t) async {
      await _calendar(t, without: _allIds, month: true);
      expect(_ferienBand, findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('a child\'s calendar still builds', (t) async {
      await _calendar(t, without: _allIds, child: (id: kidId, from: _today));
      expect(
        find.widgetWithText(FloatingActionButton, _de.calendarNewEvent),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  });

  group('a module of the test fills every slot', () {
    final opened = <String>[];
    final marker = FamilyModule(
      id: 'marker',
      name: (_) => 'Marker',
      description: (_) => 'Marker',
      icon: Icons.flag,
      contributions: [
        calendarFabSlot.add(
          CalendarFabAction(
            id: 'marker',
            icon: Icons.flag,
            tooltip: (_) => 'Marker',
            offered: (_) => true,
            onPressed: (_) {},
          ),
        ),
        calendarOccurrenceOpenSlot.add((context, occurrence) {
          if (occurrence.title != 'Markiert') return false;
          opened.add(occurrence.eventId);
          return true;
        }),
        eventEditorFieldsSlot.add(
          (fields) => Text(
            'marker-field ${fields.draft.title}',
            key: const ValueKey('marker-field'),
          ),
        ),
        eventOwnerActionSlot.add(
          (event) => Text(
            'marker-owner ${event.id}',
            key: const ValueKey('marker-owner'),
          ),
        ),
        newEventTileSlot.add(
          NewEventTile(
            key: const ValueKey('marker-tile'),
            title: (_) => 'Marker tile',
            line: (_) => 'beside the birthday',
            icon: Icons.flag,
            after: EventStarter.birthday,
            offered: (_) => true,
            onTap: (_, _) async => true,
          ),
        ),
        newEventTileSlot.add(
          NewEventTile(
            key: const ValueKey('marker-tile-last'),
            title: (_) => 'Marker last',
            line: (_) => 'at the end',
            icon: Icons.flag,
            offered: (_) => true,
            onTap: (_, _) async => false,
          ),
        ),
        newEventSectionSlot.add(
          NewEventSection(
            title: (_) => 'Marker section',
            shown: (_) => true,
            tiles: [
              NewEventTile(
                key: const ValueKey('marker-section-tile'),
                title: (_) => 'Marker in section',
                line: (_) => 'first',
                icon: Icons.flag,
                offered: (_) => true,
                onTap: (_, _) async => false,
              ),
            ],
            starters: const [EventStarter.cinema],
          ),
        ),
        eventFileDestinationSlot.add(
          EventFileDestination(
            offered: (_) => true,
            button: (bytes, {required filled}) => Text(
              'marker-file ${bytes.length} $filled',
              key: const ValueKey('marker-file'),
            ),
          ),
        ),
      ],
    );

    setUp(opened.clear);

    testWidgets('its button floats above Neuer Termin', (t) async {
      await _calendar(t, extra: [marker]);
      final button = _key('calendar-marker');
      expect(button, findsOneWidget);
      final newEvent = find.widgetWithText(
        FloatingActionButton,
        _de.calendarNewEvent,
      );
      expect(t.getTopLeft(button).dy, lessThan(t.getTopLeft(newEvent).dy));
      // Below the trips' button: the module list's order.
      expect(t.getTopLeft(button).dy, greaterThan(t.getTopLeft(_tripsFab).dy));
    });

    testWidgets('it opens its own appointment, the others the editor', (
      t,
    ) async {
      final c = await _calendar(
        t,
        extra: [marker],
        items: [_occurrence('Markiert'), _occurrence('Zahnarzt')],
        events: {'e-Zahnarzt': _event('Zahnarzt')},
      );
      await _tap(t, find.text('Markiert').first);
      expect(opened, ['e-Markiert']);
      expect(find.byType(EventEditorPage), findsNothing);
      await _tap(t, find.text('Zahnarzt').first);
      expect(find.byType(EventEditorPage), findsOneWidget);
      c.read(routerProvider).pop();
      await t.pumpAndSettle();
    });

    testWidgets('its field sits after the picture, before Speichern', (
      t,
    ) async {
      await _calendar(t, extra: [marker], without: const {'rituals'});
      await _editor(t);
      final field = _key('marker-field');
      expect(field, findsOneWidget);
      final save = find.widgetWithText(
        FilledButton,
        _de.save,
        skipOffstage: false,
      );
      expect(t.getTopLeft(field).dy, greaterThan(t.getTopLeft(_picture).dy));
      expect(t.getTopLeft(field).dy, lessThan(t.getTopLeft(save).dy));
    });

    testWidgets('its way to the owner sits under the editor\'s note', (
      t,
    ) async {
      final c = await _calendar(
        t,
        extra: [marker],
        without: const {'trips'},
        events: {'e-Sardinien': _event('Sardinien', tripId: 't1')},
      );
      unawaited(
        c
            .read(routerProvider)
            .push(Routes.eventEdit, extra: _editArgs('e-Sardinien')),
      );
      await t.pumpAndSettle();
      final owner = _key('marker-owner');
      expect(find.text('marker-owner e-Sardinien'), findsOneWidget);
      expect(
        t.getTopLeft(owner).dy,
        greaterThan(t.getTopLeft(_key('trip-event-notice')).dy),
      );
    });

    testWidgets('its tiles: beside the birthday, at the end, its section', (
      t,
    ) async {
      await _calendar(t, extra: [marker]);
      await _newEventPage(t);
      // The tiles of the built-in section, in reading order.
      final keys = _tileKeysInOrder(t);
      final birthday = keys.indexOf('event-template-builtin-birthday');
      expect(keys[birthday + 1], 'marker-tile');
      final last = keys.indexOf('marker-tile-last');
      expect(last, greaterThan(birthday));
      for (final s in EventStarter.general) {
        expect(
          keys.indexOf('event-template-builtin-${s.name}'),
          lessThan(last),
          reason: '${s.name} comes before the tile at the end',
        );
      }
      // Its section comes after the school's: its own tile first, then its starter.
      final heading = find.text('Marker section', skipOffstage: false);
      expect(heading, findsOneWidget);
      expect(
        t.getTopLeft(heading).dy,
        greaterThan(t.getTopLeft(_schoolHeading).dy),
      );
      expect(
        keys.indexOf('marker-section-tile'),
        lessThan(keys.lastIndexOf('event-template-builtin-cinema')),
      );
      // A tile that says so closes Neuer Termin.
      await _tap(t, _key('marker-tile'));
      expect(find.byType(EventTemplatePage), findsNothing);
    });

    testWidgets('its destination for a calendar file sits under Übernehmen', (
      t,
    ) async {
      final c = await _calendar(t, extra: [marker], without: const {'trips'});
      await _import(t, c, 1);
      final file = _key('marker-file');
      expect(file, findsOneWidget);
      expect(
        t.getTopLeft(file).dy,
        greaterThan(t.getTopLeft(_key('import-event-save')).dy),
      );
      // It takes no file of several events: the calendar's own refusal stays.
      c.read(routerProvider).pop();
      await t.pumpAndSettle();
      await _import(t, c, 2);
      expect(find.text(_de.eventImportSeveral), findsOneWidget);
      expect(file, findsNothing);
    });
  });
}

EventEditArgs _editArgs(String eventId) => EventEditArgs(eventId: eventId);

/// The keys of the tiles of *Neuer Termin*, top to bottom, left to right. A built-in tile
/// that two sections show is listed twice.
List<String> _tileKeysInOrder(WidgetTester t) {
  String? keyOf(Widget w) => switch (w.key) {
    ValueKey<String>(:final value)
        when value.startsWith('event-template-') ||
            value.startsWith('marker-') =>
      value,
    _ => null,
  };
  final positioned =
      [
        for (final element
            in find
                .byWidgetPredicate((w) => keyOf(w) != null, skipOffstage: false)
                .evaluate())
          (
            key: keyOf(element.widget)!,
            at: (element.renderObject! as RenderBox).localToGlobal(Offset.zero),
          ),
      ]..sort((a, b) {
        final row = a.at.dy.compareTo(b.at.dy);
        return row != 0 ? row : a.at.dx.compareTo(b.at.dx);
      });
  return [for (final p in positioned) p.key];
}
