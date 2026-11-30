import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/birthdays/application/birthday_list_providers.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/birthdays/domain/birthday_entry.dart';
import 'package:wuselwall/features/birthdays/ui/birthday_list_page.dart';
import 'package:wuselwall/features/calendar/ui/calendar_month_layout.dart';
import 'package:wuselwall/features/calendar/ui/event_editor_page.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/rituals/domain/countdown.dart';

import '../support/fake_birthday_list.dart';
import '../support/fakes.dart';

const _oma = BirthdayEntry(
  id: 'b-oma',
  name: 'Oma',
  month: 3,
  day: 14,
  birthYear: 1956,
);
const _leap = BirthdayEntry(id: 'b-leap', name: 'Jonas', month: 2, day: 29);

/// An entry whose birthday is today, turning [age].
BirthdayEntry _today(String name, {int? age, bool? countdown}) {
  final now = DateTime.now();
  return BirthdayEntry(
    id: 'b-$name',
    name: name,
    month: now.month,
    day: now.day,
    birthYear: age == null ? null : now.year - age,
    countdown: countdown,
  );
}

void main() {
  group('a birthday entry', () {
    test('is on its day every year and says the age it reaches', () {
      expect(_oma.isOn(DateTime(2026, 3, 14)), isTrue);
      expect(_oma.isOn(DateTime(2027, 3, 14, 18)), isTrue);
      expect(_oma.isOn(DateTime(2026, 3, 15)), isFalse);
      expect(_oma.ageIn(2026), 70);
      expect(_oma.ageIn(2027), 71);
    });

    test('without a year of birth has no age', () {
      expect(_leap.ageIn(2026), isNull);
      expect(
        const BirthdayEntry(
          id: 'x',
          name: 'Baby',
          month: 5,
          day: 1,
          birthYear: 2026,
        ).ageIn(2026),
        isNull,
        reason: 'nobody turns 0',
      );
    });

    test('29 February is on 1 March in a year without one', () {
      expect(_leap.isOn(DateTime(2028, 2, 29)), isTrue);
      expect(_leap.isOn(DateTime(2026, 3, 1)), isTrue);
      expect(_leap.isOn(DateTime(2026, 2, 28)), isFalse);
      expect(_leap.isOn(DateTime(2028, 3, 1)), isFalse);
    });

    test('its next birthday is this year or the next', () {
      expect(_oma.nextFrom(DateTime(2026, 3, 14)), DateTime(2026, 3, 14));
      expect(_oma.nextFrom(DateTime(2026, 3, 15)), DateTime(2027, 3, 14));
      expect(_oma.nextFrom(DateTime(2026, 1, 2)), DateTime(2026, 3, 14));
    });

    test('its own countdown choice comes before the family setting', () {
      expect(_oma.countsDown(byDefault: false), isFalse);
      expect(_oma.countsDown(byDefault: true), isTrue);
      const always = BirthdayEntry(
        id: 'a',
        name: 'A',
        month: 1,
        day: 1,
        countdown: true,
      );
      const never = BirthdayEntry(
        id: 'n',
        name: 'N',
        month: 1,
        day: 1,
        countdown: false,
      );
      expect(always.countsDown(byDefault: false), isTrue);
      expect(never.countsDown(byDefault: true), isFalse);
    });

    test('reads the server row', () {
      final e = BirthdayEntry.fromJson({
        'id': 'b-1',
        'name': 'Oma',
        'month': 3,
        'day': 14,
        'birth_year': 1956,
        'countdown': null,
      });
      expect(
        (e.name, e.month, e.day, e.birthYear, e.countdown),
        ('Oma', 3, 14, 1956, null),
      );
    });

    test('a month has only its own days', () {
      expect(isBirthdayDay(2, 29), isTrue);
      expect(isBirthdayDay(2, 30), isFalse);
      expect(isBirthdayDay(4, 31), isFalse);
      expect(isBirthdayDay(12, 31), isTrue);
      expect(isBirthdayDay(13, 1), isFalse);
      expect(isBirthdayDay(1, 0), isFalse);
    });
  });

  group('where the list shows', () {
    final paul = Member(
      id: 'p-paul',
      displayName: 'Paul',
      color: const Color(0xFF2E7D6B),
      role: Role.member,
      active: true,
      isChild: true,
      birthday: DateTime(2018, 3, 14),
    );

    test('a day names the members first, then the list, with the ages', () {
      final day = dayBirthdays(DateTime(2026, 3, 14), [paul], [_leap, _oma]);
      expect(
        [for (final b in day) (b.name, b.age)],
        [('Paul', 8), ('Oma', 70)],
      );
      expect(day.first.entry, isNull);
      expect(day.last.entry, _oma);
      expect(dayBirthdays(DateTime(2026, 3, 15), [paul], [_oma]), isEmpty);
    });

    test('the month view has the list\'s birthdays on their days', () {
      final plan = MonthPlan.of(
        month: DateTime(2026, 3),
        occurrences: const [],
        members: const [],
        publicHolidays: const {},
        schoolHolidays: const [],
        birthdayList: [_oma, _leap],
      );
      final days = [for (final w in plan.weeks) ...w];
      MonthDay on(int d) =>
          days.firstWhere((x) => x.date == DateTime(2026, 3, d));
      expect(on(14).listedBirthdays, [_oma]);
      expect(on(1).listedBirthdays, [_leap]);
      expect(on(15).listedBirthdays, isEmpty);
    });

    test('a countdown only when the family or the entry says so', () {
      final today = DateTime(2026, 3, 10);
      List<Countdown> run(List<BirthdayEntry> list, {required bool counts}) =>
          countdowns(
            today: today,
            horizonDays: 7,
            members: const [],
            birthdayList: list,
            birthdayListCounts: counts,
          );
      expect(run([_oma], counts: false), isEmpty);
      final c = run([_oma], counts: true).single;
      expect(
        (c.kind, c.title, c.age, c.date, c.memberId, c.iconKey),
        (
          CountdownKind.birthday,
          'Oma',
          70,
          DateTime(2026, 3, 14),
          null,
          'cake',
        ),
      );
      const always = BirthdayEntry(
        id: 'a',
        name: 'Tante',
        month: 3,
        day: 12,
        countdown: true,
      );
      const never = BirthdayEntry(
        id: 'n',
        name: 'Onkel',
        month: 3,
        day: 12,
        countdown: false,
      );
      expect(run([always], counts: false).single.title, 'Tante');
      expect(run([always], counts: false).single.age, isNull);
      expect(run([never], counts: true), isEmpty);
      // Beyond the horizon: nothing yet.
      expect(
        countdowns(
          today: DateTime(2026, 3, 1),
          horizonDays: 7,
          members: const [],
          birthdayList: [_oma],
          birthdayListCounts: true,
        ),
        isEmpty,
      );
    });
  });

  group('in the app', () {
    testWidgets('the week view names a birthday of the list with its age', (
      t,
    ) async {
      await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
        birthdayList: FakeBirthdayListRepository([_today('Oma', age: 70)]),
      );
      await openTab(t, 'Kalender');
      expect(find.text('Oma wird 70'), findsOneWidget);
    });

    testWidgets(
      'the editor makes a new event a birthday: an entry of the list, no event',
      (t) async {
        final list = FakeBirthdayListRepository();
        final calendar = FakeCalendarRepository();
        await pumpApp(
          t,
          overrides: baseOverrides(
            identity: FakeIdentityRepository(current: device()),
          ),
          calendar: calendar,
          birthdayList: list,
        );
        await openTab(t, 'Kalender');
        await t.tap(find.widgetWithText(FloatingActionButton, 'Neuer Termin'));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('event-template-blank')));
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField).first, 'Oma Inge');

        final make = find.byKey(const ValueKey('event-make-birthday'));
        // The button is the form's last row, under Save.
        // The form is a lazily built list: its last row exists only once the list
        // has been scrolled to it.
        final position = t
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(EventEditorPage),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        // The list only estimates its end until it has built it: go there until
        // it stops moving.
        for (var i = 0; i < 6; i++) {
          final before = position.pixels;
          position.jumpTo(position.maxScrollExtent);
          await t.pumpAndSettle();
          if (make.evaluate().isNotEmpty && position.pixels == before) break;
        }
        await t.tap(make);
        await t.pumpAndSettle();

        // The sheet starts from the title and the event's day.
        final name = t.widget<TextField>(
          find.byKey(const ValueKey('birthday-entry-name')),
        );
        expect(name.controller!.text, 'Oma Inge');
        await t.enterText(
          find.byKey(const ValueKey('birthday-entry-year')),
          '1956',
        );
        await t.tap(find.byKey(const ValueKey('birthday-entry-save')));
        await t.pumpAndSettle();

        final today = DateTime.now();
        final saved = list.list.single;
        expect(
          (saved.name, saved.month, saved.day, saved.birthYear),
          ('Oma Inge', today.month, today.day, 1956),
        );
        expect(saved.countdown, isNull);
        // The editor and the tiles are closed, and no event was saved.
        expect(find.byType(EventEditorPage), findsNothing);
        expect(calendar.saved, isEmpty);
      },
    );

    testWidgets('an adult adds, changes and removes on the list page', (
      t,
    ) async {
      final list = FakeBirthdayListRepository([_oma]);
      final c = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
        birthdayList: list,
      );
      c.read(routerProvider).go(Routes.birthdayList);
      await t.pumpAndSettle();
      expect(find.byType(BirthdayListPage), findsOneWidget);
      expect(find.text('Oma'), findsOneWidget);
      expect(find.textContaining('14. März'), findsOneWidget);

      // Add one, without a year.
      await t.tap(find.byKey(const ValueKey('birthday-list-add')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('birthday-entry-save')));
      await t.pumpAndSettle();
      expect(find.text('Bitte einen Namen eingeben.'), findsOneWidget);
      await t.enterText(
        find.byKey(const ValueKey('birthday-entry-name')),
        'Jonas',
      );
      await t.enterText(
        find.byKey(const ValueKey('birthday-entry-year')),
        '1850',
      );
      await t.tap(find.byKey(const ValueKey('birthday-entry-save')));
      await t.pumpAndSettle();
      expect(find.text('Ein Jahr zwischen 1900 und heute'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('birthday-entry-year')), '');
      await t.tap(find.byKey(const ValueKey('birthday-entry-save')));
      await t.pumpAndSettle();
      expect(list.list.map((e) => e.name), containsAll(['Oma', 'Jonas']));
      expect(list.list.last.birthYear, isNull);
      expect(find.text('Jonas'), findsOneWidget);

      // Change Oma's year.
      await t.tap(find.text('Oma'));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('birthday-entry-year')),
        '1957',
      );
      await t.tap(find.byKey(const ValueKey('birthday-entry-save')));
      await t.pumpAndSettle();
      expect(list.list.firstWhere((e) => e.id == 'b-oma').birthYear, 1957);

      // Remove her.
      await t.tap(find.text('Oma'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('birthday-entry-delete')));
      await t.pumpAndSettle();
      expect(list.list.map((e) => e.name), ['Jonas']);
      expect(find.text('Oma'), findsNothing);
    });

    testWidgets('only an adult may change the list', (t) async {
      final adult = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(current: device()),
        ),
      );
      expect(adult.read(canEditBirthdayListProvider), isTrue);
    });

    testWidgets('a shared tablet with nobody chosen may not change the list', (
      t,
    ) async {
      final shared = await pumpApp(
        t,
        overrides: baseOverrides(
          identity: FakeIdentityRepository(
            current: device(deviceClass: DeviceClass.shared),
          ),
        ),
      );
      expect(shared.read(canEditBirthdayListProvider), isFalse);
    });
  });
}
