import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/kid/application/kid_logic.dart';

/// What of a child's day is still worth showing (issue #319): an appointment leaves
/// today's list an hour after it ended, and in the afternoon tomorrow's follow once
/// nothing of today is still to come.
void main() {
  final day = DateTime(2026, 11, 30);
  final next = DateTime(2026, 12);
  const me = 'p-anna';

  Occurrence at(
    String id, {
    int? from,
    int? to,
    DateTime? endsOn,
    bool allDay = false,
  }) => Occurrence(
    id: id,
    eventId: 'e-$id',
    calendarId: 'c',
    title: id,
    kind: EventKind.appointment,
    status: EventStatus.confirmed,
    importance: Importance.normal,
    allDay: allDay,
    start: day,
    end: endsOn ?? day,
    localStartDate: day,
    localEndDate: endsOn ?? day,
    localStarts: from == null ? null : TimeOfDay(hour: from, minute: 0),
    localEnds: to == null ? null : TimeOfDay(hour: to, minute: 0),
    attendeeIds: const [me],
  );

  List<String> shown(List<Occurrence> all, int minutesNow) => [
    for (final o in kidEventsFor(all, me, day, minutesNow: minutesNow)) o.id,
  ];

  group('kidEventsFor on today', () {
    final all = [at('swim', from: 9, to: 10), at('piano', from: 15, to: 16)];

    test('keeps a finished appointment for an hour, then lets it go', () {
      expect(shown(all, 10 * 60 + 30), ['swim', 'piano']);
      expect(shown(all, 11 * 60), ['swim', 'piano']);
      expect(shown(all, 11 * 60 + 1), ['piano']);
      expect(shown(all, 17 * 60 + 1), isEmpty);
    });

    test('keeps an all-day appointment the whole day', () {
      expect(shown([at('trip', allDay: true)], 23 * 60), ['trip']);
    });

    test('keeps one that goes on past midnight', () {
      expect(shown([at('camp', from: 8, to: 9, endsOn: next)], 20 * 60), [
        'camp',
      ]);
    });

    test('without an end, the start counts', () {
      expect(shown([at('bus', from: 8)], 9 * 60), ['bus']);
      expect(shown([at('bus', from: 8)], 9 * 60 + 1), isEmpty);
    });

    test('another day keeps everything', () {
      expect(kidEventsFor(all, me, day), hasLength(2));
    });
  });

  group('kidLooksToTomorrow', () {
    final piano = at('piano', from: 15, to: 16);

    test('not in the morning, even with nothing on', () {
      expect(kidLooksToTomorrow(const [], day, 11 * 60 + 59), isFalse);
    });

    test('in the afternoon with nothing on', () {
      expect(kidLooksToTomorrow(const [], day, 12 * 60), isTrue);
    });

    test('not while an appointment is running or still to come', () {
      expect(kidLooksToTomorrow([piano], day, 14 * 60), isFalse);
      expect(kidLooksToTomorrow([piano], day, 15 * 60 + 30), isFalse);
    });

    test('as soon as the last one has ended', () {
      expect(kidLooksToTomorrow([piano], day, 16 * 60), isTrue);
    });

    test('an all-day appointment does not hold it back', () {
      expect(
        kidLooksToTomorrow([at('trip', allDay: true)], day, 13 * 60),
        isTrue,
      );
    });
  });
}
