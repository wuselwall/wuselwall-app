import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wuselwall/core/config/config_providers.dart';

/// The origin of the server this app runs on: what invitation links and pairing QR codes
/// name (specs/20, "Choosing the server").
final currentServerProvider = Provider<Uri?>(
  (ref) => Uri.tryParse(ref.watch(appConfigProvider).supabaseUrl),
);

/// The server can read a timetable from a photo or a PDF: its OCR service is set up
/// (specs/24 "Scanning"). Announced by servers from 0.3.0 on.
const featureTimetableScan = 'timetable-scan';

/// The server has a lighter day (ADR-020): birthdays, event pictures, countdowns and
/// traditions, meal wishes, table questions and the look-back. Announced by the migration
/// 20261024110000.
const featureLighterDay = 'lighter-day';

/// The server keeps the family's event templates and suggests new ones from its
/// history (specs/28). Announced by the migration 20261025150000.
const featureEventTemplates = 'event-templates';

/// The server takes a meal wish from a wall device too, for whoever is chosen there
/// (specs/27 "Wunschessen"). Announced by the migration 20261213110000.
const featureWallWishes = 'wall-wishes';

/// The server keeps one-time codes with which a guardian resets another adult's password
/// (specs/20, Q48). Announced by the migration 20261026100000.
const featurePasswordReset = 'password-reset';

/// The server matches names with the shared dictionary and remembers the family's category
/// corrections (specs/29). Announced by the migration 20261031151000.
const featureLocalMatching = 'local-matching';

/// The server remembers which file a received event came from, so the same event sent
/// again updates it (specs/05 "Sharing one event"). Announced by the migration
/// 20261112100000.
const featureEventImport = 'event-import';

/// The server records a shopping trip in progress and tells the other adults (specs/07
/// "Telling the others"). Announced by the migration 20261114100000.
const featureShoppingStart = 'shopping-start';

/// The server keeps a reminder of its own with an event (specs/05 "A reminder for one
/// event"). Announced by the migration 20261114120000.
const featureEventReminder = 'event-reminder';

/// The server plans family trips: ideas, time windows, options and their comparison,
/// packing and to-dos, discovery (specs/30). Announced by the migration
/// 20261115110000.
const featureTrips = 'trips';

/// The server keeps one-off things a child has to bring on a day (specs/15 "One-off
/// things to bring"). Announced by the migration 20261117100000.
const featurePackItems = 'pack-items';

/// The server keeps the family's birthday list: birthdays of people outside the
/// household, with their year of birth (specs/27 "The birthday list"). Announced by the
/// migration 20261129110000.
const featureBirthdayList = 'birthday-list';

/// The server offers opt-in weather and map services through the family's own server
/// (ADR-023, specs/30 "Services"). Announced by the migration 20261115100000.
const featureServices = 'services';

/// The server imports a region's school holidays for the whole household, without naming
/// a school, so Ferien are taken from the family's region with the Stundenplan off (ADR-024).
/// Announced by the migration 20261130130000.
const featureHouseholdHolidays = 'household-holidays';

/// The server finds appointments by what they say (FR-10.2, specs/05 "Finding an
/// appointment"). Announced by the functions themselves: it needs no migration.
const featureSearch = 'search';

/// The server has the family's switches for its functions (ADR-024, `module.<id>`), and a
/// new family chooses them once (specs/20 "Choosing the functions"). Announced by the
/// migration 20261130100000.
const featureModules = 'modules';

/// Whether the server this app runs on mails sign-in codes. Without mail, E1 signs up and
/// signs in with a password, and a forgotten password is reset with a guardian's code
/// (specs/20 "Choosing the server", Q48). A build with a compiled-in server has mail.
final emailCodeSignInProvider = Provider<bool>(
  (ref) => ref.watch(appConfigProvider).server?.emailCode ?? true,
);

/// Whether the server this app runs on takes its first account only with the setup key
/// (specs/20 "Claiming the server"): it has no family yet and is not set to `open`. Its
/// front door leads to the claim, and only the address announced with the key may sign
/// up. A server that does not say, or a compiled-in one, counts as claimed.
final setupKeyRequiredProvider = Provider<bool>((ref) {
  final server = ref.watch(appConfigProvider).server;
  return server?.claimed == false && server?.householdCreation != 'open';
});

/// Whether the server this app runs on announces [feature] in its discovery document.
/// A build with a compiled-in server (development, the demo) has no document and is
/// taken to support everything.
final serverSupportsProvider = Provider.family<bool, String>((ref, feature) {
  final server = ref.watch(appConfigProvider).server;
  return server == null || server.features.contains(feature);
});

/// This app's version ("1.1.0"), for the settings' versions line. Overridden in tests and
/// in the demo.
final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

const featureAdultSettingsPin = 'adult-settings-pin';

/// Whether the server has the trips (specs/30); without, every entry point is hidden.
final tripsSupportedProvider = Provider<bool>(
  (ref) => ref.watch(serverSupportsProvider(featureTrips)),
);

/// Whether the server keeps one-off things to bring; without, every way to note one is
/// hidden (the packing list still shows the subjects' equipment).
final packItemsSupportedProvider = Provider<bool>(
  (ref) => ref.watch(serverSupportsProvider(featurePackItems)),
);

/// Whether the server keeps a birthday list; without, the list, the editor's button and
/// the setting are hidden.
final birthdayListSupportedProvider = Provider<bool>(
  (ref) => ref.watch(serverSupportsProvider(featureBirthdayList)),
);

/// Whether the server has the opt-in services (ADR-023); without, the settings page and
/// every weather, place and route line are hidden.
final servicesSupportedProvider = Provider<bool>(
  (ref) => ref.watch(serverSupportsProvider(featureServices)),
);
