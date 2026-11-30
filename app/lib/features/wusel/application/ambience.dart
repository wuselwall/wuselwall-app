import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color, DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/region/application/holiday_providers.dart';
import 'package:wuselwall/features/region/domain/holiday_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';

/// The seasons of the northern hemisphere, by month (specs/26 "Seasons and occasions").
enum Season { spring, summer, autumn, winter }

Season seasonOf(DateTime date) => switch (date.month) {
  3 || 4 || 5 => Season.spring,
  6 || 7 || 8 => Season.summer,
  9 || 10 || 11 => Season.autumn,
  _ => Season.winter,
};

/// The occasions that can decorate the wall and the Today header. Each is one
/// household switch (`ambience.*`).
enum Occasion {
  season,
  birthday,
  ferien,
  advent,
  easterWestern,
  easterOrthodox,
  newYear,
  christmas,
  stNicholas,
  nationalDay;

  /// The holidays: dated celebrations whose default follows the country, as opposed to
  /// the seasons, birthdays and the Ferien every family has.
  bool get isHoliday => switch (this) {
    season || birthday || ferien => false,
    _ => true,
  };

  /// The occasion whose switch is [key], or null for any other key.
  static Occasion? ofKey(String key) {
    for (final o in values) {
      if (occasionKey(o) == key) return o;
    }
    return null;
  }
}

/// When the evening's sky begins: the second time of `board.day_parts` (specs/26 "Day
/// phases"), 17:00 when unset.
const defaultEveningStart = 17 * 60;

/// The day's sky turns to morning's after [NightHours.end] and to the day's at 10:00.
const _dayStart = 10 * 60;

/// The phase of the day the sky shows (specs/26 "Day phases"): morning from the end of
/// the night ([hours]) until 10, day until [eveningStart] (minutes after midnight),
/// evening until the night begins. A night that starts after midnight keeps the
/// evening's sky until then.
SkyPhase skyPhaseAt(
  DateTime now, {
  required bool night,
  NightHours hours = NightHours.standard,
  int eveningStart = defaultEveningStart,
}) {
  if (night) return SkyPhase.night;
  final m = now.hour * 60 + now.minute;
  if (m >= hours.end && m < _dayStart) return SkyPhase.morning;
  if (m >= _dayStart && m < eveningStart) return SkyPhase.day;
  return SkyPhase.evening;
}

/// How far the evening sun has set (specs/26 "Day phases": it sets in the band during
/// the hour before night): 0 until an hour before [NightHours.start], then up to 11/12
/// in five-minute steps, so the sky repaints twelve times in that hour and no more.
/// Without a night ([NightHours.start] equal to its end) the sun never sets.
double sunsetAt(DateTime now, {NightHours hours = NightHours.standard}) {
  if (hours.start == hours.end) return 0;
  final m = now.hour * 60 + now.minute;
  final untilNight = (hours.start - m) % (24 * 60);
  if (untilNight == 0 || untilNight > 60) return 0;
  return ((60 - untilNight) ~/ 5) / 12;
}

/// One stretch of the region's or a school's days off, as the sky reads it: its first and
/// last day, and its `kind` as the server names it (`holiday` for school holidays,
/// `public_holiday`, `closure`, …).
typedef HolidaySpan = ({DateTime startsOn, DateTime endsOn, String kind});

/// Whether [date] is the first or the last free day of the school holidays in
/// [holidays], or neither. The stretch is every free day in a row around the Ferien
/// (`kind` `holiday`): the weekends before and after them, public holidays and closure
/// days count too, and back-to-back holidays are one stretch. So the ribbon says
/// "Ferien!" on the Saturday school ended for, and "Morgen ist wieder Schule" on the
/// Sunday before it starts again. A long weekend without Ferien is no stretch.
FerienEdge? ferienEdgeOn(Iterable<HolidaySpan> holidays, DateTime date) {
  bool on(DateTime d, HolidaySpan h) =>
      !d.isBefore(DateUtils.dateOnly(h.startsOn)) &&
      !d.isAfter(DateUtils.dateOnly(h.endsOn));
  bool ferien(DateTime d) =>
      holidays.any((h) => h.kind == 'holiday' && on(d, h));
  bool free(DateTime d) =>
      d.weekday == DateTime.saturday ||
      d.weekday == DateTime.sunday ||
      holidays.any((h) => on(d, h));
  DateTime shift(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  final today = DateUtils.dateOnly(date);
  if (!free(today)) return null;
  final first = !free(shift(today, -1));
  final last = !free(shift(today, 1));
  if (!first && !last) return null;
  // The stretch must hold Ferien; summer holidays are long, so look far enough.
  var hasFerien = false;
  for (var d = today; free(d) && !hasFerien; d = shift(d, first ? 1 : -1)) {
    hasFerien = ferien(d);
    if (calendarDaysBetween(today, d).abs() > 120) break;
  }
  if (!hasFerien) return null;
  return first ? FerienEdge.first : FerienEdge.last;
}

/// Whole calendar days from [from] to [to], whatever their times of day. Counted on
/// UTC dates: two local midnights are 23 or 25 hours apart across a clock change, so
/// `difference().inDays` would lose a day there.
@visibleForTesting
int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Western Easter Sunday, by the Gregorian computus (the "anonymous" algorithm).
DateTime westernEaster(int year) {
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime(year, month, day);
}

/// Orthodox Easter Sunday: the Julian computus (Meeus), converted to the Gregorian
/// calendar. The Julian calendar runs 13 days behind from 1900 to 2099.
DateTime orthodoxEaster(int year) {
  final a = year % 4;
  final b = year % 7;
  final c = year % 19;
  final d = (19 * c + 15) % 30;
  final e = (2 * a + 4 * b - d + 34) % 7;
  final month = (d + e + 114) ~/ 31;
  final day = ((d + e + 114) % 31) + 1;
  final offset = year < 2100 ? 13 : 14;
  return DateTime(year, month, day + offset);
}

/// How many Advent candles burn on [date]: one from the first Sunday of Advent, one
/// more each Sunday, four from the fourth until Christmas Eve; 0 outside Advent.
int adventCandles(DateTime date) {
  final d = DateUtils.dateOnly(date);
  final christmas = DateTime(d.year, 12, 25);
  // The fourth Sunday of Advent is the last Sunday before Christmas Day.
  final back = christmas.weekday == DateTime.sunday ? 7 : christmas.weekday;
  final fourth = DateTime(d.year, 12, 25 - back);
  if (d.isAfter(DateTime(d.year, 12, 24))) return 0;
  for (var n = 4; n >= 1; n--) {
    final sunday = DateTime(
      fourth.year,
      fourth.month,
      fourth.day - 7 * (4 - n),
    );
    if (!d.isBefore(sunday)) return n;
  }
  return 0;
}

/// Countries whose public Easter holiday falls on the Orthodox date (specs/26
/// "Defaults per country"). Everyone else defaults to the Western date and Advent.
const _orthodoxCountries = {
  'GR',
  'CY',
  'RO',
  'BG',
  'RS',
  'ME',
  'MK',
  'MD',
  'UA',
  'GE',
  'BY',
  'RU',
};

/// Countries with a default for the church-year occasions. A region outside both
/// lists has only the occasions every country has.
const _westernCountries = {
  'DE',
  'AT',
  'CH',
  'LI',
  'LU',
  'BE',
  'NL',
  'FR',
  'ES',
  'PT',
  'IT',
  'SM',
  'VA',
  'MT',
  'IE',
  'GB',
  'DK',
  'NO',
  'SE',
  'FI',
  'IS',
  'EE',
  'LV',
  'LT',
  'PL',
  'CZ',
  'SK',
  'HU',
  'SI',
  'HR',
  'BA',
  'AL',
  'AD',
  'MC',
};

/// Orthodox churches that keep Christmas by the Julian calendar, on 7 January.
const _julianChristmasCountries = {'RS', 'ME', 'MK', 'GE', 'BY', 'RU'};

/// Where Saint Nicholas brings his presents on 6 December (5 December in the
/// Netherlands): Nikolaus, Samichlaus, Sinterklaas, Mikołaj, Mikuláš, Mikulás, Miklavž.
const _stNicholasCountries = {
  'DE',
  'AT',
  'CH',
  'LI',
  'LU',
  'BE',
  'NL',
  'PL',
  'CZ',
  'SK',
  'HU',
  'SI',
  'HR',
};

/// Each country's national day as (month, day): the day its people celebrate the
/// country, which is not always the founding date.
const nationalDays = <String, (int, int)>{
  'AD': (9, 8),
  'AL': (11, 28),
  'AT': (10, 26),
  'BA': (3, 1),
  'BE': (7, 21),
  'BG': (3, 3),
  'BY': (7, 3),
  'CH': (8, 1),
  'CY': (10, 1),
  'CZ': (10, 28),
  'DE': (10, 3),
  'DK': (6, 5),
  'EE': (2, 24),
  'ES': (10, 12),
  'FI': (12, 6),
  'FR': (7, 14),
  'GE': (5, 26),
  'GR': (3, 25),
  'HR': (5, 30),
  'HU': (8, 20),
  'IE': (3, 17),
  'IS': (6, 17),
  'IT': (6, 2),
  'LI': (8, 15),
  'LT': (2, 16),
  'LU': (6, 23),
  'LV': (11, 18),
  'MC': (11, 19),
  'MD': (8, 27),
  'ME': (7, 13),
  'MK': (9, 8),
  'MT': (9, 21),
  'NL': (4, 27),
  'NO': (5, 17),
  'PL': (5, 3),
  'PT': (6, 10),
  'RO': (12, 1),
  'RS': (2, 15),
  'RU': (6, 12),
  'SE': (6, 6),
  'SI': (6, 25),
  'SK': (9, 1),
  'SM': (9, 3),
  'UA': (8, 24),
};

/// Whether [occasion] is on in [country] while the household has not decided: the
/// default the settings show and `auto` stands for.
bool occasionDefault(Occasion occasion, String? country) => switch (occasion) {
  Occasion.season || Occasion.birthday || Occasion.ferien => true,
  Occasion.newYear => false,
  Occasion.advent ||
  Occasion.easterWestern => _westernCountries.contains(country),
  Occasion.easterOrthodox => _orthodoxCountries.contains(country),
  Occasion.christmas =>
    _westernCountries.contains(country) || _orthodoxCountries.contains(country),
  Occasion.stNicholas => _stNicholasCountries.contains(country),
  Occasion.nationalDay => nationalDays.containsKey(country),
};

/// Whether [occasion] is on for a household in [country] whose switch says [stored]
/// (true, false, 'on', 'off' or 'auto').
bool occasionOn(Occasion occasion, Object? stored, String? country) =>
    switch (stored) {
      true || 'on' => true,
      false || 'off' => false,
      _ => occasionDefault(occasion, country),
    };

/// Whether [date] is Christmas in [country]: 24 to 26 December, or 6 to 7 January
/// where the church keeps the Julian calendar.
bool isChristmas(DateTime date, String? country) =>
    _julianChristmasCountries.contains(country)
    ? date.month == 1 && (date.day == 6 || date.day == 7)
    : date.month == 12 && date.day >= 24 && date.day <= 26;

/// Whether [date] is Saint Nicholas' day: 6 December, the eve before in the
/// Netherlands.
bool isStNicholas(DateTime date, String? country) =>
    date.month == 12 && date.day == (country == 'NL' ? 5 : 6);

/// Whether [date] is [country]'s national day ([nationalDays]). The Dutch King's Day
/// moves to the 26th when the 27th is a Sunday.
bool isNationalDay(DateTime date, String? country) {
  final (month, day) = nationalDays[country] ?? (0, 0);
  if (country == 'NL' &&
      DateTime(date.year, 4, 27).weekday == DateTime.sunday) {
    return date.month == 4 && date.day == 26;
  }
  return date.month == month && date.day == day;
}

/// The household switch of [o].
String occasionKey(Occasion o) => switch (o) {
  Occasion.season => 'ambience.season',
  Occasion.birthday => 'ambience.birthdays',
  Occasion.ferien => 'ambience.ferien',
  Occasion.advent => 'ambience.advent',
  Occasion.easterWestern => 'ambience.easter_western',
  Occasion.easterOrthodox => 'ambience.easter_orthodox',
  Occasion.newYear => 'ambience.new_year',
  Occasion.christmas => 'ambience.christmas',
  Occasion.stNicholas => 'ambience.st_nicholas',
  Occasion.nationalDay => 'ambience.national_day',
};

/// What the sky shows today: the phase, the season and today's occasions.
@immutable
class Ambience {
  const Ambience({
    required this.phase,
    this.season,
    this.advent = 0,
    this.easter = false,
    this.newYear = false,
    this.christmas = false,
    this.stNicholas = false,
    this.nationalDay,
    this.ferien,
    this.birthdays = const [],
    this.sunset = 0,
  });

  final SkyPhase phase;

  /// How far the evening sun has gone down, 0–1 ([sunsetAt]).
  final double sunset;

  /// Null when the household switched the seasons off.
  final Season? season;

  /// Advent candles burning, 0 outside Advent.
  final int advent;

  /// Eggs in the hills.
  final bool easter;
  final bool newYear;

  /// A Christmas tree on the hill.
  final bool christmas;

  /// Saint Nicholas' boot, filled.
  final bool stNicholas;

  /// The country whose flag flies today, on its national day.
  final String? nationalDay;

  /// The holidays' first or last day: the ribbon's text comes from the screen.
  final FerienEdge? ferien;

  /// The stored colours of the members whose birthday is today.
  final List<Color> birthdays;

  // By value: the sky repaints only when what it shows changes.
  @override
  bool operator ==(Object other) =>
      other is Ambience &&
      other.phase == phase &&
      other.season == season &&
      other.advent == advent &&
      other.easter == easter &&
      other.newYear == newYear &&
      other.christmas == christmas &&
      other.stNicholas == stNicholas &&
      other.nationalDay == nationalDay &&
      other.ferien == ferien &&
      other.sunset == sunset &&
      listEquals(other.birthdays, birthdays);

  @override
  int get hashCode => Object.hash(
    phase,
    season,
    advent,
    easter,
    newYear,
    christmas,
    stNicholas,
    nationalDay,
    ferien,
    sunset,
    Object.hashAll(birthdays),
  );
}

/// The first or the last day of the school holidays.
enum FerienEdge { first, last }

/// Computes today's [Ambience] from the date and the household's switches. [phase],
/// when given, is the sky's phase already worked out from the time of day.
@visibleForTesting
Ambience ambienceFor(
  DateTime now, {
  required bool night,
  required LighterDay day,
  NightHours hours = NightHours.standard,
  int eveningStart = defaultEveningStart,
  SkyPhase? phase,
  FerienEdge? ferien,
  List<Color> birthdays = const [],
  double? sunset,
}) {
  bool on(Occasion o) =>
      occasionOn(o, day.occasionSwitches[occasionKey(o)], day.country);
  bool aroundEaster(DateTime easter) =>
      calendarDaysBetween(easter, now).abs() <= 2;
  return Ambience(
    phase:
        phase ??
        skyPhaseAt(now, night: night, hours: hours, eveningStart: eveningStart),
    season: on(Occasion.season) ? seasonOf(now) : null,
    advent: on(Occasion.advent) ? adventCandles(now) : 0,
    easter:
        (on(Occasion.easterWestern) && aroundEaster(westernEaster(now.year))) ||
        (on(Occasion.easterOrthodox) && aroundEaster(orthodoxEaster(now.year))),
    newYear:
        on(Occasion.newYear) &&
        ((now.month == 12 && now.day == 31) ||
            (now.month == 1 && now.day == 1)),
    christmas: on(Occasion.christmas) && isChristmas(now, day.country),
    stNicholas: on(Occasion.stNicholas) && isStNicholas(now, day.country),
    nationalDay: on(Occasion.nationalDay) && isNationalDay(now, day.country)
        ? day.country
        : null,
    ferien: on(Occasion.ferien) ? ferien : null,
    birthdays: on(Occasion.birthday) ? birthdays : const [],
    sunset: sunset ?? sunsetAt(now, hours: hours),
  );
}

/// Today's first or last day of the school holidays, for the sky's ribbon, from the
/// family's holidays. Holidays are core (ADR-024): the ribbon shows whatever modules are
/// switched off, the Stundenplan included.
final ferienEdgeTodayProvider = Provider.autoDispose<FerienEdge?>(
  (ref) => ferienEdgeOn([
    for (final h
        in ref.watch(householdHolidaysProvider).value ??
            const <HolidayRecord>[])
      (startsOn: h.startsOn, endsOn: h.endsOn, kind: h.kind),
  ], ref.watch(nowProvider.select(DateUtils.dateOnly))),
);

/// When this household's evening sky begins: the second time of `board.day_parts`, or
/// 17:00 while the settings load and against a server without them.
final eveningStartProvider = Provider.autoDispose<int>((ref) {
  final entries = ref.watch(householdSettingsProvider).value;
  if (entries == null) return defaultEveningStart;
  final parts = resolveSetting(entries, 'board.day_parts')?.value;
  if (parts is! List || parts.length < 2) return defaultEveningStart;
  return clockMinutes(parts[1]) ?? defaultEveningStart;
});

/// Today's ambience for this household. Rebuilds when the date, the phase or the
/// sunset's step changes, and equal values do not repaint the sky.
final ambienceProvider = Provider.autoDispose<Ambience>((ref) {
  final night = ref.watch(nightProvider);
  final hours = ref.watch(nightHoursProvider);
  final eveningStart = ref.watch(eveningStartProvider);
  // The phases change on the minute the settings say, not on the hour; the clock ticks
  // every second, so only the date and the phase are selected.
  final (date, phase, sunset) = ref.watch(
    nowProvider.select(
      (n) => (
        DateUtils.dateOnly(n),
        skyPhaseAt(n, night: night, hours: hours, eveningStart: eveningStart),
        sunsetAt(n, hours: hours),
      ),
    ),
  );
  final day = ref.watch(lighterDayProvider);
  return ambienceFor(
    date,
    phase: phase,
    sunset: sunset,
    night: night,
    day: day,
    ferien: ref.watch(ferienEdgeTodayProvider),
    birthdays: [
      for (final m in ref.watch(birthdaysTodayMembersProvider)) m.color,
    ],
  );
});
