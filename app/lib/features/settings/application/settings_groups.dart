import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/config/config_providers.dart';
import 'package:wuselwall/core/notifications/notification_scheduler_provider.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';
import 'package:wuselwall/features/settings/application/settings_access.dart';
import 'package:wuselwall/features/settings/application/settings_slots.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';
import 'package:wuselwall/features/settings/domain/household_setting.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';

/// Einstellungen is a short page of groups; each group opens its own page of sections
/// (specs/21, "Where the settings live"). This file is the map: which group holds which
/// catalogue key and which other row, and what a device shows of it in Basic and Advanced.
/// The pages only draw what this says, so a group with nothing to show has no tile.
enum SettingsGroup {
  personal,
  notifications,
  family,
  tasks,
  calendar,
  meals,
  shopping,
  pocketMoney,
  photos,
  rituals,
  celebrations,
  kitchen,
  devices,
  account,
  server,
  help,
}

/// The headings inside a group page. [none] is a section without a heading.
enum SettingsSectionId {
  none,
  functions,
  wusel,
  sound,
  notifyDay,
  notifyEvents,
  notifyBirthdays,
  notifyShopping,
  notifySchool,
  notifyPocketMoney,
  tableQuestion,
  weekReview,
  countdowns,
  learnedWords,
  holidays,
  throughTheYear,
  assistants,
  connections,
  thisDevice,
  allDevices,
  signIn,
  security,
  leave,
  other,
}

/// A row of a group page that is not a catalogue setting: a link to a page, a tile with
/// its own control, or a list.
enum SettingsTile {
  familyProfile,
  members,
  tripHome,
  baselines,
  birthdayList,
  notificationAccess,
  shortcutKeys,
  familyQuestions,
  language,
  appearance,
  devices,
  feedTokens,
  externalCalendars,
  services,
  schoolHolidays,
  learnedWords,
  pocketMoney,
  photoSource,
  signInMethods,
  security,
  leaveFamily,
  deleteAccount,
  server,
  gettingStarted,
  versions,
  licences;

  /// Whether Basic shows it. Hiding changes nothing it controls. Account and security
  /// stays whole in Basic: a parent looking for the password or leaving the family should
  /// not need Advanced, and the group's title promises them (specs/21).
  bool get basic => switch (this) {
    feedTokens ||
    externalCalendars ||
    learnedWords ||
    server ||
    // The keys for Siri and other apps have always been under Advanced (specs/12).
    shortcutKeys ||
    // Ferien are also kept on the Stundenplan's own page.
    schoolHolidays => false,
    _ => true,
  };

  /// Whether a module draws the row ([settingsTileSlot]) rather than Settings itself.
  bool get drawnByModule => switch (this) {
    learnedWords ||
    familyQuestions ||
    shortcutKeys ||
    tripHome ||
    pocketMoney ||
    photoSource ||
    services => true,
    _ => false,
  };

  bool visible(SettingsEnv env) => switch (this) {
    notificationAccess => env.personalPhone && env.notificationsAvailable,
    // The wall's device class cannot edit these. The settings search uses the
    // same visibility rules as the group pages.
    members ||
    tripHome ||
    baselines ||
    feedTokens ||
    externalCalendars ||
    schoolHolidays ||
    shortcutKeys => !env.wall,
    familyQuestions =>
      !env.wall && env.resolve('rituals.table_question') != null,
    signInMethods ||
    security ||
    leaveFamily ||
    deleteAccount => env.personalPhone,
    server => env.hasServer,
    // Weather and maps of the trips (ADR-023): only where the server has them.
    services => !env.wall && env.services,
    // The birthday list (specs/27): only where the server keeps one.
    birthdayList => env.birthdayList,
    // What the family taught the app is for its guardians to read and forget.
    learnedWords => env.guardian && env.localMatching,
    // The children's accounts: only where the server keeps them (specs/31).
    pocketMoney => env.resolve('pocket_money.currency') != null,
    // The family's photo source (specs/32): only where the server keeps one, and the
    // wall has no settings page for it.
    photoSource => !env.wall && env.resolve('photos.screensaver') != null,
    _ => true,
  };
}

sealed class SettingsItem {
  const SettingsItem();

  /// The row's name in a link to its group page (`?row=`): the search opens the page
  /// with it and the page shows that row. A catalogue key has a dot, a tile's name none.
  String get rowId;
}

/// A catalogue setting, drawn as a [SettingRow].
final class SettingKey extends SettingsItem {
  const SettingKey(this.key);

  final String key;

  @override
  String get rowId => key;
}

final class SettingTileItem extends SettingsItem {
  const SettingTileItem(this.tile);

  final SettingsTile tile;

  @override
  String get rowId => tile.name;
}

class SettingsSection {
  const SettingsSection(this.id, this.items, {this.gate});

  final SettingsSectionId id;
  final List<SettingsItem> items;

  /// Further condition on the whole section, such as "on a personal phone".
  final bool Function(SettingsEnv env)? gate;
}

bool _personalPhone(SettingsEnv env) => env.personalPhone;

bool _notWall(SettingsEnv env) => !env.wall;

const _device = SettingsSectionId.thisDevice;

/// The groups in the order of the top page, and for each the sections of its page.
const settingsGroupSections = <SettingsGroup, List<SettingsSection>>{
  SettingsGroup.personal: [
    SettingsSection(SettingsSectionId.wusel, [
      SettingKey('member.wusel'),
      SettingKey('member.wusel_outfit'),
    ]),
    SettingsSection(SettingsSectionId.sound, [
      SettingKey('member.completion_sound'),
    ]),
    // A key belongs to one person: whoever is acting makes their own (specs/12).
    SettingsSection(SettingsSectionId.assistants, [
      SettingTileItem(SettingsTile.shortcutKeys),
    ]),
  ],
  // What a person's own phone tells them (specs/21 "Notifications"): first whether it
  // may, then one section per subject, a module's only while the module is on. All of
  // it is the acting person's own, and none of it exists on a shared device or the wall.
  SettingsGroup.notifications: [
    SettingsSection(_device, [
      SettingTileItem(SettingsTile.notificationAccess),
    ], gate: _personalPhone),
    SettingsSection(SettingsSectionId.notifyDay, [
      SettingKey('notify.morning_summary'),
    ], gate: _personalPhone),
    SettingsSection(SettingsSectionId.notifyEvents, [
      SettingKey('notify.event_reminder'),
      SettingKey('calendar.tentative_nudge'),
    ], gate: _personalPhone),
    SettingsSection(SettingsSectionId.notifyBirthdays, [
      SettingKey('notify.birthday_reminder'),
    ], gate: _personalPhone),
    SettingsSection(SettingsSectionId.notifyShopping, [
      SettingKey('notify.shopping_start'),
    ], gate: _personalPhone),
    SettingsSection(SettingsSectionId.notifySchool, [
      SettingKey('notify.packing_reminder'),
    ], gate: _personalPhone),
    SettingsSection(SettingsSectionId.notifyPocketMoney, [
      SettingKey('notify.pocket_money_request'),
      SettingKey('notify.pocket_money_booked'),
    ], gate: _personalPhone),
  ],
  SettingsGroup.family: [
    SettingsSection(SettingsSectionId.none, [
      SettingTileItem(SettingsTile.familyProfile),
      SettingKey('household.region'),
      // Where the trips count their distances from: the family's home (specs/30).
      SettingTileItem(SettingsTile.tripHome),
      SettingTileItem(SettingsTile.members),
      SettingTileItem(SettingsTile.baselines),
      SettingTileItem(SettingsTile.birthdayList),
      SettingKey('household.kid_shopping'),
      SettingKey('household.kid_calendar'),
    ]),
    // The family's switches for whole functions (ADR-024). A server older than them
    // has no such keys and the section does not show.
    SettingsSection(SettingsSectionId.functions, [
      SettingKey('module.school'),
      SettingKey('module.tasks'),
      SettingKey('module.meals'),
      SettingKey('module.shopping'),
      SettingKey('module.trips'),
      SettingKey('module.rituals'),
      SettingKey('module.services'),
      SettingKey('module.assistants'),
      SettingKey('module.pocket_money'),
      SettingKey('module.photos'),
    ]),
  ],
  SettingsGroup.tasks: [
    SettingsSection(SettingsSectionId.none, [
      SettingKey('tasks.points.duty_default'),
      SettingKey('tasks.points.bonus_default'),
      SettingKey('tasks.kind_default'),
      SettingKey('tasks.verification_default'),
      SettingKey('tasks.jokers_per_month'),
      SettingKey('tasks.reward_approval_default'),
    ]),
  ],
  SettingsGroup.calendar: [
    SettingsSection(SettingsSectionId.none, [
      SettingKey('calendar.members_edit_own_events'),
      SettingKey('calendar.key_default'),
      SettingKey('school.members_report_changes'),
      SettingKey('school.equipment_hint'),
      // Ferien and free days are the family's (specs/15 "Holidays"), core (ADR-024):
      // their page is there whatever is switched off.
      SettingTileItem(SettingsTile.schoolHolidays),
    ]),
    SettingsSection(SettingsSectionId.connections, [
      SettingTileItem(SettingsTile.feedTokens),
      SettingTileItem(SettingsTile.externalCalendars),
      SettingTileItem(SettingsTile.services),
    ]),
  ],
  SettingsGroup.meals: [
    SettingsSection(SettingsSectionId.none, [
      SettingKey('meals.warm_meal.school_day'),
      SettingKey('meals.warm_meal.free_day'),
      SettingKey('meals.away_means_not_eating'),
      SettingKey('meals.care_lunch_cutoff'),
      SettingKey('meals.wishes'),
      SettingKey('meals.wishes_per_week'),
    ]),
  ],
  SettingsGroup.shopping: [
    SettingsSection(SettingsSectionId.learnedWords, [
      SettingTileItem(SettingsTile.learnedWords),
    ]),
  ],
  // Pocket money's own group (specs/31), only while the module is on: its keys and its
  // row belong to the module.
  SettingsGroup.pocketMoney: [
    SettingsSection(SettingsSectionId.none, [
      SettingTileItem(SettingsTile.pocketMoney),
      SettingKey('pocket_money.currency'),
      SettingKey('pocket_money.allow_advance'),
      SettingKey('pocket_money.on_wall'),
    ]),
  ],
  // The photos' own group (specs/32), only while the module is on: the source first,
  // then its four settings. Not on the wall.
  SettingsGroup.photos: [
    SettingsSection(SettingsSectionId.none, [
      SettingTileItem(SettingsTile.photoSource),
      SettingKey('photos.screensaver'),
      SettingKey('photos.screensaver_minutes'),
      SettingKey('photos.memories'),
      SettingKey('photos.trip_weeks'),
    ], gate: _notWall),
  ],
  SettingsGroup.rituals: [
    SettingsSection(SettingsSectionId.tableQuestion, [
      SettingKey('rituals.table_question'),
      SettingKey('rituals.table_question.lunch'),
      SettingKey('rituals.table_question.dinner'),
      SettingKey('rituals.table_question_age_limit'),
      SettingTileItem(SettingsTile.familyQuestions),
    ]),
    SettingsSection(SettingsSectionId.weekReview, [
      SettingKey('rituals.week_review'),
    ]),
    SettingsSection(SettingsSectionId.countdowns, [
      SettingKey('rituals.countdown_days'),
      SettingKey('rituals.countdown_return'),
      SettingKey('rituals.countdown_birthday_list'),
    ]),
  ],
  SettingsGroup.celebrations: [
    SettingsSection(SettingsSectionId.throughTheYear, [
      SettingKey('ambience.season'),
      SettingKey('ambience.ferien'),
      SettingKey('ambience.birthdays'),
    ]),
    // Through the year's order.
    SettingsSection(SettingsSectionId.holidays, [
      SettingKey('ambience.easter_western'),
      SettingKey('ambience.easter_orthodox'),
      SettingKey('ambience.national_day'),
      SettingKey('ambience.st_nicholas'),
      SettingKey('ambience.advent'),
      SettingKey('ambience.christmas'),
      SettingKey('ambience.new_year'),
    ]),
  ],
  SettingsGroup.kitchen: [
    SettingsSection(SettingsSectionId.none, [
      SettingKey('board.member_label'),
      SettingKey('board.rollover'),
      SettingKey('board.day_parts'),
    ]),
  ],
  SettingsGroup.devices: [
    SettingsSection(_device, [
      SettingTileItem(SettingsTile.language),
      SettingTileItem(SettingsTile.appearance),
      SettingKey('device.night_hours'),
      SettingKey('device.sky'),
      SettingKey('device.sounds'),
      SettingKey('device.wusel'),
      SettingKey('device.pixel_shift'),
    ]),
    SettingsSection(SettingsSectionId.allDevices, [
      SettingTileItem(SettingsTile.devices),
    ]),
  ],
  SettingsGroup.account: [
    SettingsSection(SettingsSectionId.signIn, [
      SettingTileItem(SettingsTile.signInMethods),
    ]),
    SettingsSection(SettingsSectionId.security, [
      SettingTileItem(SettingsTile.security),
    ]),
    SettingsSection(SettingsSectionId.leave, [
      SettingTileItem(SettingsTile.leaveFamily),
      SettingTileItem(SettingsTile.deleteAccount),
    ]),
  ],
  SettingsGroup.server: [
    SettingsSection(SettingsSectionId.none, [
      SettingTileItem(SettingsTile.server),
    ]),
  ],
  SettingsGroup.help: [
    SettingsSection(SettingsSectionId.none, [
      SettingTileItem(SettingsTile.gettingStarted),
      SettingTileItem(SettingsTile.versions),
      SettingTileItem(SettingsTile.licences),
    ]),
  ],
};

/// In the catalogue but read by nothing, so not offered: the idle return is fixed at
/// 60 s, and the two notifications wait for #143; they come back here once something
/// applies them. The question deck's choice stays for the previous app release, the
/// children's ages replaced it (specs/27).
const unusedSettingKeys = {
  'rituals.table_question_deck',
  'device.idle_revert_seconds',
  'notify.task_verified',
  'notify.redemption_request',
};

/// The settings Basic shows: what most families decide once. Everything else, and any
/// setting a newer catalogue adds, waits under Advanced and applies all the same.
const basicSettingKeys = {
  'module.school',
  'module.tasks',
  'module.meals',
  'module.shopping',
  'module.trips',
  'module.rituals',
  'module.services',
  'module.assistants',
  'module.pocket_money',
  'module.photos',
  'household.region',
  'household.kid_shopping',
  'household.kid_calendar',
  'tasks.jokers_per_month',
  'tasks.reward_approval_default',
  'calendar.members_edit_own_events',
  'meals.warm_meal.school_day',
  'meals.warm_meal.free_day',
  'device.night_hours',
  'member.completion_sound',
  'notify.morning_summary',
  'notify.event_reminder',
  'notify.birthday_reminder',
  'notify.packing_reminder',
  'notify.shopping_start',
  'notify.pocket_money_request',
  'notify.pocket_money_booked',
  'pocket_money.currency',
  'pocket_money.allow_advance',
  'pocket_money.on_wall',
  'photos.screensaver',
  'photos.memories',
  // A lighter day (specs/21): switching Wusel off must be easy to find.
  'member.wusel',
  'rituals.table_question',
  'meals.wishes',
  'rituals.week_review',
  // Without it Basic would show holidays but no seasons.
  'ambience.season',
  // The holidays (`ambience.*` of an [Occasion.isHoliday]) are not listed: Basic shows
  // those the family's country celebrates, and any the family changed
  // ([SettingsEnv.showsKey]).
};

/// Every catalogue key the groups place, in page order.
Iterable<String> get placedSettingKeys sync* {
  for (final sections in settingsGroupSections.values) {
    for (final section in sections) {
      for (final item in section.items) {
        if (item case SettingKey(:final key)) yield key;
      }
    }
  }
}

/// The group a setting this app does not know belongs to, judging by its key's prefix;
/// null when the prefix says nothing (those wait in "Other" under Help and about).
SettingsGroup? groupForUnknownKey(String key) {
  final prefix = key.split('.').first;
  return switch (prefix) {
    'member' => SettingsGroup.personal,
    'notify' => SettingsGroup.notifications,
    'household' || 'module' => SettingsGroup.family,
    'tasks' => SettingsGroup.tasks,
    'calendar' || 'school' => SettingsGroup.calendar,
    'meals' => SettingsGroup.meals,
    'rituals' => SettingsGroup.rituals,
    'ambience' => SettingsGroup.celebrations,
    'board' => SettingsGroup.kitchen,
    'pocket_money' => SettingsGroup.pocketMoney,
    'photos' => SettingsGroup.photos,
    'device' => SettingsGroup.devices,
    _ => null,
  };
}

/// The module a catalogue setting belongs to (ADR-024), or null for a core setting. A
/// module's settings show only while it is on. The switch `module.<id>` itself is core.
String? moduleOfSettingKey(String key) => switch (key) {
  'household.kid_shopping' || 'notify.shopping_start' => 'shopping',
  'notify.pocket_money_request' ||
  'notify.pocket_money_booked' => 'pocket_money',
  'notify.packing_reminder' => 'school',
  'meals.wishes' || 'meals.wishes_per_week' => 'rituals',
  _ => switch (key.split('.').first) {
    'tasks' => 'tasks',
    'meals' => 'meals',
    'shopping' => 'shopping',
    'school' => 'school',
    'trips' => 'trips',
    'rituals' => 'rituals',
    'services' => 'services',
    'pocket_money' => 'pocket_money',
    'photos' => 'photos',
    _ => null,
  },
};

/// The modules a catalogue setting needs on: its own, and for a setting of the meal plan
/// that another module owns (the rituals' meal wishes) the meal plan as well, so the
/// Meals group is gone with the meal plan.
Set<String> modulesOfSettingKey(String key) => {
  ?moduleOfSettingKey(key),
  if (key.startsWith('meals.')) 'meals',
};

/// The module a tile belongs to, or null for a core tile.
String? moduleOfSettingsTile(SettingsTile tile) => switch (tile) {
  SettingsTile.learnedWords => 'shopping',
  SettingsTile.services => 'services',
  SettingsTile.familyQuestions => 'rituals',
  SettingsTile.shortcutKeys => 'assistants',
  SettingsTile.tripHome => 'trips',
  SettingsTile.pocketMoney => 'pocket_money',
  SettingsTile.photoSource => 'photos',
  _ => null,
};

/// What the groups need to know about this device and the moment: the view, who is
/// acting, what the device is, and the catalogue the server sent.
class SettingsEnv {
  const SettingsEnv({
    required this.entries,
    this.advanced = false,
    this.deviceClass,
    this.deviceId,
    this.acting,
    this.notificationsAvailable = false,
    this.hasServer = false,
    this.ownOnly = false,
    this.guardian = false,
    this.localMatching = true,
    this.services = false,
    this.birthdayList = false,
    this.modulesOff = const {},
    this.moduleTiles,
  });

  final List<SettingEntry> entries;
  final bool advanced;
  final DeviceClass? deviceClass;
  final String? deviceId;
  final String? acting;
  final bool notificationsAvailable;
  final bool hasServer;

  /// The person acting is a guardian (a personal phone's own profile, or whoever tapped
  /// their avatar at a shared device). Only what a guardian may read or change shows.
  final bool guardian;

  /// The server keeps the family's learned words (`local-matching`, specs/29). True when
  /// built by hand, as a server that does not say counts as current.
  final bool localMatching;

  /// The server has the opt-in services of the trips (ADR-023): weather and maps.
  final bool services;

  /// The server keeps a birthday list (`birthday-list`, specs/27).
  final bool birthdayList;

  /// The modules the family switched off (ADR-024): their settings and tiles do not show.
  final Set<String> modulesOff;

  /// The rows the enabled modules draw on this device ([settingsTileSlot]): a row
  /// [SettingsTile.drawnByModule] shows only when its module put it here. Null when the
  /// environment is built by hand, where [modulesOff] alone decides.
  final Set<SettingsTile>? moduleTiles;

  /// A non-guardian at a shared or kiosk device: only the settings the server lets a
  /// member change for themselves (`self_service`, member scope), no tiles.
  final bool ownOnly;

  bool get personalPhone => deviceClass == DeviceClass.personal;

  bool get wall => deviceClass == DeviceClass.kiosk;

  /// The country of `household.region` (`CH` of `CH-ZH`), for the holidays' defaults.
  String? get country => switch (resolve('household.region')?.value) {
    final String region => region.split('-').first.toUpperCase(),
    _ => null,
  };

  /// Whether Basic shows [key]: a holiday the family's country celebrates, or one the
  /// family switched itself, so a switch never disappears under the finger; otherwise
  /// [basicSettingKeys].
  bool _basic(String key) {
    final occasion = Occasion.ofKey(key);
    if (occasion == null || !occasion.isHoliday) {
      return basicSettingKeys.contains(key);
    }
    return occasionDefault(occasion, country) ||
        !(resolve(key)?.isDefault ?? true);
  }

  SettingsEnv copyWith({bool? advanced}) => SettingsEnv(
    entries: entries,
    advanced: advanced ?? this.advanced,
    deviceClass: deviceClass,
    deviceId: deviceId,
    acting: acting,
    notificationsAvailable: notificationsAvailable,
    hasServer: hasServer,
    ownOnly: ownOnly,
    guardian: guardian,
    localMatching: localMatching,
    services: services,
    birthdayList: birthdayList,
    modulesOff: modulesOff,
    moduleTiles: moduleTiles,
  );

  /// The definition of [key] in the catalogue, or null on a server without it.
  SettingEntry? resolve(String key) => resolveSetting(entries, key);

  /// Whether the page draws a row for [key]: the server has it, this view shows it, and
  /// the target it needs exists (a member's setting needs someone acting, a device's
  /// setting a device).
  bool showsKey(String key) {
    if (unusedSettingKeys.contains(key)) return false;
    if (modulesOfSettingKey(key).any(modulesOff.contains)) return false;
    final definition = resolve(key);
    if (definition == null) return false;
    if (!advanced && !_basic(key)) return false;
    if (ownOnly &&
        !(definition.scope == SettingScope.member && definition.selfService)) {
      return false;
    }
    return switch (definition.scope) {
      SettingScope.member => acting != null,
      SettingScope.device => deviceId != null,
      SettingScope.household => true,
    };
  }

  /// Catalogue keys no group places and the app does not hide: a newer server's
  /// settings. They show under Advanced.
  List<String> get unplacedKeys {
    final placed = placedSettingKeys.toSet();
    return [
      for (final key in {for (final e in entries) e.key})
        if (!placed.contains(key) && !unusedSettingKeys.contains(key)) key,
    ];
  }
}

/// A section as one device draws it: the headings and rows left after the view, the
/// server and the device have had their say.
class VisibleSection {
  const VisibleSection(this.id, this.items);

  final SettingsSectionId id;
  final List<SettingsItem> items;
}

/// The sections of [group] for [env], without any that would be empty. Unknown settings
/// of a newer server join the end of the group their prefix names (Advanced only), or
/// Help and about's "Other".
List<VisibleSection> visibleSections(SettingsGroup group, SettingsEnv env) {
  // Both hold only what belongs to one person.
  if ((group == SettingsGroup.personal ||
          group == SettingsGroup.notifications) &&
      env.acting == null) {
    return const [];
  }
  final result = <VisibleSection>[];
  for (final section in settingsGroupSections[group]!) {
    if (section.gate case final gate? when !gate(env)) continue;
    final items = [
      for (final item in section.items)
        if (switch (item) {
          SettingKey(:final key) => env.showsKey(key),
          SettingTileItem(:final tile) =>
            !env.ownOnly &&
                (env.advanced || tile.basic) &&
                !env.modulesOff.contains(moduleOfSettingsTile(tile)) &&
                (!tile.drawnByModule ||
                    (env.moduleTiles?.contains(tile) ?? true)) &&
                tile.visible(env),
        })
          item,
    ];
    if (items.isNotEmpty) result.add(VisibleSection(section.id, items));
  }
  if (env.advanced) {
    final other = [
      for (final key in env.unplacedKeys)
        if ((groupForUnknownKey(key) ?? SettingsGroup.help) == group &&
            env.showsKey(key))
          SettingKey(key),
    ];
    if (other.isNotEmpty) {
      result.add(VisibleSection(SettingsSectionId.other, other));
    }
  }
  return result;
}

/// How many rows [group] shows in [env]; zero hides the group's tile.
int visibleItemCount(SettingsGroup group, SettingsEnv env) =>
    [for (final section in visibleSections(group, env)) ...section.items]
        .length;

/// The groups the top page lists for [env], in order.
List<SettingsGroup> visibleGroups(SettingsEnv env) => [
  for (final group in SettingsGroup.values)
    if (visibleItemCount(group, env) > 0) group,
];

/// Whether Advanced would show more than [env] does, here in [group] (or, with a null
/// [group], on the top page): the cue for the "more under Advanced" hint.
bool hasHiddenSettings(SettingsEnv env, {SettingsGroup? group}) {
  if (env.advanced) return false;
  final all = env.copyWith(advanced: true);
  final groups = group == null ? SettingsGroup.values : [group];
  return groups.any((g) => visibleItemCount(g, all) > visibleItemCount(g, env));
}

/// The environment of this device now. The catalogue is empty while it loads or when the
/// server did not answer; a group that only holds settings then has no tile, the others
/// stay.
final settingsEnvProvider = Provider.autoDispose<SettingsEnv>((ref) {
  final device = ref.watch(deviceProvider).value;
  // A member's own page has no Basic/Advanced switch: it lists everything they may change.
  final ownOnly = ref.watch(settingsAccessProvider) == SettingsAccess.own;
  final acting = ref.watch(actingProfileProvider);
  final guardians = {
    for (final m in ref.watch(membersProvider).value ?? const <Member>[])
      if (m.isGuardian) m.id,
  };
  final enabled = {for (final m in ref.watch(enabledModulesProvider)) m.id};
  return SettingsEnv(
    entries: ref.watch(householdSettingsProvider).value ?? const [],
    advanced: ownOnly || ref.watch(showAdvancedSettingsProvider),
    ownOnly: ownOnly,
    deviceClass: device?.deviceClass,
    deviceId: device?.deviceId,
    acting: acting,
    notificationsAvailable: ref.watch(notificationSchedulerProvider).available,
    hasServer: ref.watch(appConfigProvider).server != null,
    guardian: acting != null && guardians.contains(acting),
    localMatching: ref.watch(serverSupportsProvider(featureLocalMatching)),
    services: ref.watch(servicesSupportedProvider),
    birthdayList: ref.watch(birthdayListSupportedProvider),
    // Switched off, or off because a module it requires is (or, in a test, left out).
    modulesOff: {
      for (final entry in ref.watch(moduleSwitchesProvider).entries)
        if (!entry.value) entry.key,
      for (final module in [
        ...familyModules,
        ...ref.watch(familyModulesProvider),
      ])
        if (!enabled.contains(module.id)) module.id,
    },
    moduleTiles: {
      for (final row in ref.slot(settingsTileSlot))
        if (row.available?.call(ref) ?? true) row.tile,
    },
  );
});
