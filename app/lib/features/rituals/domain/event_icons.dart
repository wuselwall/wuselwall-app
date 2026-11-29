import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/matching/dictionary.dart';
import 'package:wuselwall/core/matching/matcher.dart';
import 'package:wuselwall/core/matching/normalize.dart';
import 'package:wuselwall/core/text/suggest.dart';

/// The groups of the full-screen picture chooser, in the order it shows them.
enum EventIconGroup {
  celebrations,
  appointments,
  schoolWork,
  sport,
  music,
  outings,
  home,
}

/// The content icons an event can carry (specs/27, `event.icon_key`): Fluent Emoji
/// pictures rendered by scripts/emoji-pictures.mjs, set `events`, by group. Each key is
/// in exactly one group.
const eventIconsByGroup = <EventIconGroup, List<String>>{
  EventIconGroup.celebrations: _celebrations,
  EventIconGroup.appointments: _appointments,
  EventIconGroup.schoolWork: _schoolWork,
  EventIconGroup.sport: _sport,
  EventIconGroup.music: _music,
  EventIconGroup.outings: _outings,
  EventIconGroup.home: _home,
};

const _celebrations = [
  'cake', 'balloon', 'gift', 'christmas', 'nikolaus', 'advent', 'easter', //
  'new_year', 'carnival', 'halloween', 'lantern', 'valentine', 'wedding', //
  'church', 'menorah', 'diwali', 'eid', //
  'party', 'toast', 'graduation', 'baby', 'ring', 'flowers', 'national_day', //
  'lunar_new_year', 'memorial', 'harvest', //
];
const _appointments = [
  'doctor', 'dentist', 'eye', 'vaccine', 'hospital', 'physio', 'talk', //
  'haircut', 'beauty', 'vet', 'cleaner', 'repair', 'office', 'bank', 'law', //
  'pharmacy', 'blood', 'ear', 'xray', 'pregnancy', 'emergency', 'ortho', //
  'post', 'photo', 'tailor', //
];
const _schoolWork = [
  'backpack', 'book', 'work', 'meeting', 'call', 'exam', 'school_trip', //
  'kindergarten', 'school', 'report', 'computer', 'science', 'language', //
  'presentation', 'deadline', //
];
const _sport = [
  'football', 'basketball', 'swim', 'bicycle', 'ski', 'skating', 'sled', //
  'tennis', 'riding', 'dance', 'gymnastics', 'martial_arts', 'climbing', //
  'running', 'yoga', 'hiking', //
  'volleyball', 'handball', 'table_tennis', 'badminton', 'golf', //
  'bowling', 'ice_hockey', 'skateboard', 'sailing', 'canoe', 'boxing', //
  'snowboard', 'fishing', //
];
const _music = [
  'music', 'singing', 'piano', 'guitar', 'violin', 'trumpet', 'flute', //
  'saxophone', 'drums', 'accordion', 'maracas', //
  'horn', 'banjo', 'djembe', 'concert', 'music_theory', 'headphones', //
  'recording', 'bell', 'disco', 'orchestra', //
];
const _outings = [
  'cinema', 'game_die', 'zoo', 'ferris', 'beach', 'plane', 'tent', 'pizza', //
  'croissant', //
  'museum', 'playground', 'park', 'mountain', 'boat', 'train', 'aquarium', //
  'theme_park', 'circus', 'farm', 'ice_cream', 'art', 'gaming', 'bonfire', //
];
const _home = [
  'house', 'broom', 'laundry', 'garden', 'car', 'shopping', 'cooking', //
  'baking', 'groceries', 'moving', 'delivery', 'recycling', 'dog', //
  'babysitter', 'diy', 'keys', 'bath', 'star', //
];

/// The picture on each group's tab in the chooser.
const eventIconTabPicture = <EventIconGroup, String>{
  EventIconGroup.celebrations: 'balloon',
  EventIconGroup.appointments: 'doctor',
  EventIconGroup.schoolWork: 'backpack',
  EventIconGroup.sport: 'football',
  EventIconGroup.music: 'music',
  EventIconGroup.outings: 'ferris',
  EventIconGroup.home: 'house',
};

/// Every event picture, in the chooser's order.
const eventIconKeys = [
  ..._celebrations,
  ..._appointments,
  ..._schoolWork,
  ..._sport,
  ..._music,
  ..._outings,
  ..._home,
];

/// The picture of [key]; null for none or an icon this app does not know.
String? eventIconAsset(String? key) =>
    key != null && eventIconKeys.contains(key)
    ? 'assets/emoji/events/$key.png'
    : null;

/// How many pictures the editor's short row shows besides "no picture" and "more".
const eventIconRowSize = 10;

/// The row's pictures for a family without history, most common first.
const eventIconCommon = [
  'cake', 'doctor', 'haircut', 'football', 'swim', 'music', 'cinema', //
  'pizza', 'plane', 'cleaner', 'gift', 'balloon', //
];

/// How many of the family's most recently used pictures lead, before the most used.
const _recentFirst = 4;

/// The family's own pictures, from its earlier appointments ([history], as
/// `eventTitleHistoryProvider` groups them): the [_recentFirst] used most recently
/// first, then the others by how often they were used. Unknown keys are left out.
List<String> familyEventIcons(Iterable<TextSuggestion> history) {
  final count = <String, int>{};
  final last = <String, DateTime>{};
  for (final entry in history) {
    final key = entry.iconKey;
    if (key == null || !eventIconKeys.contains(key)) continue;
    count[key] = (count[key] ?? 0) + entry.count;
    final used = entry.lastUsed;
    if (used != null && (last[key] == null || used.isAfter(last[key]!))) {
      last[key] = used;
    }
  }
  final epoch = DateTime.utc(0);
  int byRecent(String a, String b) =>
      (last[b] ?? epoch).compareTo(last[a] ?? epoch);
  final recent = count.keys.toList()..sort(byRecent);
  final lead = recent.take(_recentFirst).toList();
  final rest = recent.skip(_recentFirst).toList()
    ..sort((a, b) {
      final byCount = count[b]!.compareTo(count[a]!);
      return byCount != 0 ? byCount : byRecent(a, b);
    });
  return [...lead, ...rest];
}

/// The short row: the [family]'s pictures, filled up with [eventIconCommon], [size] in
/// all. A [selected] picture that is not among them takes the last place, so the
/// choice is always seen and a tap on the row never moves the others.
List<String> eventIconRow({
  required List<String> family,
  String? selected,
  int size = eventIconRowSize,
}) {
  final row = <String>[];
  for (final key in [...family, ...eventIconCommon]) {
    if (row.length == size) break;
    if (!row.contains(key)) row.add(key);
  }
  if (selected != null &&
      eventIconKeys.contains(selected) &&
      !row.contains(selected)) {
    if (row.length == size) row.removeLast();
    row.add(selected);
  }
  return row;
}

/// The pictures [query] finds, best first: a picture whose name ([nameOf], in the
/// device's language) has a word starting with the query, then the picture the
/// [matcher] makes of the query as a title ("Posaunenstunde"), then pictures one of
/// whose dictionary words ([words], every language) starts with it ("posa"). Case,
/// accents and umlauts do not matter. An empty query finds nothing.
List<String> searchEventIcons(
  String query, {
  required String Function(String key) nameOf,
  MatchDictionary? words,
  Matcher? matcher,
}) {
  final q = normalizeText(query);
  if (q.isEmpty) return const [];
  bool startsAWord(String normalized) =>
      normalized.startsWith(q) || normalized.contains(' $q');

  final hits = <String>[
    for (final key in eventIconKeys)
      if (startsAWord(normalizeText(nameOf(key)))) key,
  ];
  final matched = matcher?.match(query)?.iconKey;
  if (matched != null &&
      eventIconKeys.contains(matched) &&
      !hits.contains(matched)) {
    hits.add(matched);
  }
  if (words != null) {
    final byWord = <String>{
      for (final entry in words.entries)
        if (eventIconKeys.contains(entry.key) && entry.words.any(startsAWord))
          entry.key,
    };
    for (final key in eventIconKeys) {
      if (byWord.contains(key) && !hits.contains(key)) hits.add(key);
    }
  }
  return hits;
}

/// The heading of [group] in the chooser.
String eventIconGroupName(AppLocalizations l10n, EventIconGroup group) =>
    switch (group) {
      EventIconGroup.celebrations => l10n.eventIconGroup_celebrations,
      EventIconGroup.appointments => l10n.eventIconGroup_appointments,
      EventIconGroup.schoolWork => l10n.eventIconGroup_schoolWork,
      EventIconGroup.sport => l10n.eventIconGroup_sport,
      EventIconGroup.music => l10n.eventIconGroup_music,
      EventIconGroup.outings => l10n.eventIconGroup_outings,
      EventIconGroup.home => l10n.eventIconGroup_home,
    };

/// What the icon shows, for the chooser's labels and tooltips and screen readers.
String eventIconName(AppLocalizations l10n, String key) => switch (key) {
  'cake' => l10n.eventIcon_cake,
  'game_die' => l10n.eventIcon_game_die,
  'pizza' => l10n.eventIcon_pizza,
  'cinema' => l10n.eventIcon_cinema,
  'croissant' => l10n.eventIcon_croissant,
  'book' => l10n.eventIcon_book,
  'hiking' => l10n.eventIcon_hiking,
  'beach' => l10n.eventIcon_beach,
  'plane' => l10n.eventIcon_plane,
  'zoo' => l10n.eventIcon_zoo,
  'tent' => l10n.eventIcon_tent,
  'football' => l10n.eventIcon_football,
  'music' => l10n.eventIcon_music,
  'gift' => l10n.eventIcon_gift,
  'balloon' => l10n.eventIcon_balloon,
  'backpack' => l10n.eventIcon_backpack,
  'swim' => l10n.eventIcon_swim,
  'ferris' => l10n.eventIcon_ferris,
  'house' => l10n.eventIcon_house,
  'broom' => l10n.eventIcon_broom,
  'cleaner' => l10n.eventIcon_cleaner,
  'doctor' => l10n.eventIcon_doctor,
  'dentist' => l10n.eventIcon_dentist,
  'haircut' => l10n.eventIcon_haircut,
  'vet' => l10n.eventIcon_vet,
  'bicycle' => l10n.eventIcon_bicycle,
  'ski' => l10n.eventIcon_ski,
  'dance' => l10n.eventIcon_dance,
  'riding' => l10n.eventIcon_riding,
  'tennis' => l10n.eventIcon_tennis,
  'guitar' => l10n.eventIcon_guitar,
  'laundry' => l10n.eventIcon_laundry,
  'garden' => l10n.eventIcon_garden,
  'car' => l10n.eventIcon_car,
  'work' => l10n.eventIcon_work,
  'shopping' => l10n.eventIcon_shopping,
  'christmas' => l10n.eventIcon_christmas,
  'nikolaus' => l10n.eventIcon_nikolaus,
  'advent' => l10n.eventIcon_advent,
  'easter' => l10n.eventIcon_easter,
  'new_year' => l10n.eventIcon_new_year,
  'carnival' => l10n.eventIcon_carnival,
  'halloween' => l10n.eventIcon_halloween,
  'lantern' => l10n.eventIcon_lantern,
  'valentine' => l10n.eventIcon_valentine,
  'wedding' => l10n.eventIcon_wedding,
  'church' => l10n.eventIcon_church,
  'menorah' => l10n.eventIcon_menorah,
  'diwali' => l10n.eventIcon_diwali,
  'eid' => l10n.eventIcon_eid,
  'eye' => l10n.eventIcon_eye,
  'vaccine' => l10n.eventIcon_vaccine,
  'hospital' => l10n.eventIcon_hospital,
  'physio' => l10n.eventIcon_physio,
  'talk' => l10n.eventIcon_talk,
  'beauty' => l10n.eventIcon_beauty,
  'repair' => l10n.eventIcon_repair,
  'office' => l10n.eventIcon_office,
  'bank' => l10n.eventIcon_bank,
  'law' => l10n.eventIcon_law,
  'meeting' => l10n.eventIcon_meeting,
  'call' => l10n.eventIcon_call,
  'basketball' => l10n.eventIcon_basketball,
  'skating' => l10n.eventIcon_skating,
  'sled' => l10n.eventIcon_sled,
  'gymnastics' => l10n.eventIcon_gymnastics,
  'martial_arts' => l10n.eventIcon_martial_arts,
  'climbing' => l10n.eventIcon_climbing,
  'running' => l10n.eventIcon_running,
  'yoga' => l10n.eventIcon_yoga,
  'singing' => l10n.eventIcon_singing,
  'piano' => l10n.eventIcon_piano,
  'violin' => l10n.eventIcon_violin,
  'trumpet' => l10n.eventIcon_trumpet,
  'flute' => l10n.eventIcon_flute,
  'saxophone' => l10n.eventIcon_saxophone,
  'drums' => l10n.eventIcon_drums,
  'accordion' => l10n.eventIcon_accordion,
  'maracas' => l10n.eventIcon_maracas,
  'party' => l10n.eventIcon_party,
  'toast' => l10n.eventIcon_toast,
  'graduation' => l10n.eventIcon_graduation,
  'baby' => l10n.eventIcon_baby,
  'ring' => l10n.eventIcon_ring,
  'flowers' => l10n.eventIcon_flowers,
  'national_day' => l10n.eventIcon_national_day,
  'lunar_new_year' => l10n.eventIcon_lunar_new_year,
  'memorial' => l10n.eventIcon_memorial,
  'harvest' => l10n.eventIcon_harvest,
  'pharmacy' => l10n.eventIcon_pharmacy,
  'blood' => l10n.eventIcon_blood,
  'ear' => l10n.eventIcon_ear,
  'xray' => l10n.eventIcon_xray,
  'pregnancy' => l10n.eventIcon_pregnancy,
  'emergency' => l10n.eventIcon_emergency,
  'ortho' => l10n.eventIcon_ortho,
  'post' => l10n.eventIcon_post,
  'photo' => l10n.eventIcon_photo,
  'tailor' => l10n.eventIcon_tailor,
  'exam' => l10n.eventIcon_exam,
  'school_trip' => l10n.eventIcon_school_trip,
  'kindergarten' => l10n.eventIcon_kindergarten,
  'school' => l10n.eventIcon_school,
  'report' => l10n.eventIcon_report,
  'computer' => l10n.eventIcon_computer,
  'science' => l10n.eventIcon_science,
  'language' => l10n.eventIcon_language,
  'presentation' => l10n.eventIcon_presentation,
  'deadline' => l10n.eventIcon_deadline,
  'volleyball' => l10n.eventIcon_volleyball,
  'handball' => l10n.eventIcon_handball,
  'table_tennis' => l10n.eventIcon_table_tennis,
  'badminton' => l10n.eventIcon_badminton,
  'golf' => l10n.eventIcon_golf,
  'bowling' => l10n.eventIcon_bowling,
  'ice_hockey' => l10n.eventIcon_ice_hockey,
  'skateboard' => l10n.eventIcon_skateboard,
  'sailing' => l10n.eventIcon_sailing,
  'canoe' => l10n.eventIcon_canoe,
  'boxing' => l10n.eventIcon_boxing,
  'snowboard' => l10n.eventIcon_snowboard,
  'fishing' => l10n.eventIcon_fishing,
  'horn' => l10n.eventIcon_horn,
  'banjo' => l10n.eventIcon_banjo,
  'djembe' => l10n.eventIcon_djembe,
  'concert' => l10n.eventIcon_concert,
  'music_theory' => l10n.eventIcon_music_theory,
  'headphones' => l10n.eventIcon_headphones,
  'recording' => l10n.eventIcon_recording,
  'bell' => l10n.eventIcon_bell,
  'disco' => l10n.eventIcon_disco,
  'orchestra' => l10n.eventIcon_orchestra,
  'museum' => l10n.eventIcon_museum,
  'playground' => l10n.eventIcon_playground,
  'park' => l10n.eventIcon_park,
  'mountain' => l10n.eventIcon_mountain,
  'boat' => l10n.eventIcon_boat,
  'train' => l10n.eventIcon_train,
  'aquarium' => l10n.eventIcon_aquarium,
  'theme_park' => l10n.eventIcon_theme_park,
  'circus' => l10n.eventIcon_circus,
  'farm' => l10n.eventIcon_farm,
  'ice_cream' => l10n.eventIcon_ice_cream,
  'art' => l10n.eventIcon_art,
  'gaming' => l10n.eventIcon_gaming,
  'bonfire' => l10n.eventIcon_bonfire,
  'cooking' => l10n.eventIcon_cooking,
  'baking' => l10n.eventIcon_baking,
  'groceries' => l10n.eventIcon_groceries,
  'moving' => l10n.eventIcon_moving,
  'delivery' => l10n.eventIcon_delivery,
  'recycling' => l10n.eventIcon_recycling,
  'dog' => l10n.eventIcon_dog,
  'babysitter' => l10n.eventIcon_babysitter,
  'diy' => l10n.eventIcon_diy,
  'keys' => l10n.eventIcon_keys,
  'bath' => l10n.eventIcon_bath,
  _ => l10n.eventIcon_star,
};
