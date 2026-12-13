// Which modules show on which screen, and every combination of them (issue #355).
//
// The set of modules of a screen is derived, not typed: it is the modules whose
// contributions go into the slots the screen reads (ADR-024), plus the modules whose DATA
// the screen draws itself without a slot (the timetable in the wall's presence rows, the
// meal in a child's greeting). The typed parts are which slots a screen reads and which
// data it shows; module_matrix_test.dart checks the slots against the slot files, and
// module_outside_set_test.dart proves that no module outside a screen's set changes a
// single pixel of it, so a part that shows through data cannot stay unlisted.
import 'dart:io';

import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/modules/family_module.dart';

/// A screen with a picture per combination of its modules.
class ModuleScreen {
  const ModuleScreen(this.id, this.slots, {this.data = const {}});

  /// Names the golden folder and the files.
  final String id;

  /// The slots (by their names, such as `board.zone`) whose contents this screen draws.
  final Set<String> slots;

  /// Modules that show on this screen through data the screen draws itself, not through a
  /// slot, with what shows. Merged into the screen's set.
  final Map<String, String> data;
}

/// The wall (the week board) as it stands, without a child's detail.
const _wallData = {
  'school': 'the school spans ("8-11:45") in the children\'s presence rows, from the board\'s school days',
  'meals': 'the meal in the header\'s next-up line, from the board\'s meal',
};

const wallScreen = ModuleScreen('wall', {
  'board.header_middle',
  'board.zone',
  'board.footer',
  'wusel.wall_occasion',
  'wusel.wall_wave',
}, data: _wallData);

/// The wall with a child's detail open: the timetable is the school's part of it.
const wallChildScreen = ModuleScreen('wall_child', {
  'board.header_middle',
  'board.zone',
  'board.footer',
  'board.child_week',
  'wusel.wall_occasion',
  'wusel.wall_wave',
}, data: _wallData);

/// Today in the adult register.
const todayScreen = ModuleScreen('today', {
  'today.alert',
  'today.card',
  'today.moment',
  'today.start_step',
  'today.agenda',
  'today.summary',
  'today.notice',
});

/// "Mein Tag" of the kid home, with the bar of its tabs.
const _kidData = {
  'meals': 'the meal line in Wusel\'s greeting and the meal card, from the meal plan',
};

const kidTodayScreen = ModuleScreen('kid_today', {
  'kid.balance',
  'kid.greeting_news',
  'kid.under_greeting',
  'kid.today_sections',
  'kid.after_meal',
  'kid.tab',
}, data: _kidData);

/// The simple view of a child under twelve.
const kidSimpleScreen = ModuleScreen('kid_simple', {
  'kid.balance',
  'kid.greeting_news',
  'kid.under_greeting',
  'kid.simple_lead',
  'kid.simple_before_events',
  'kid.after_meal',
  'kid.simple_end',
  'kid.simple_page',
}, data: _kidData);

/// The adult home's navigation, as a bar on a phone and as a rail on a wide window.
const navBarScreen = ModuleScreen('nav_bar', {'home.section'});
const navRailScreen = ModuleScreen('nav_rail', {'home.section'});

/// The search page.
const searchScreen = ModuleScreen('search', {'search.source'});

/// "Neuer Termin", the calendar's page of tiles.
const newEventScreen = ModuleScreen('new_event', {
  'calendar.new_event_tile',
  'calendar.new_event_section',
});

/// The editor of a new event: the fields modules add (countdown, tradition).
const eventEditorScreen = ModuleScreen('event_editor', {
  'calendar.editor_fields',
});

/// The editor of an event that belongs to a trip: the way to the trip.
const eventEditorTripScreen = ModuleScreen('event_editor_trip', {
  'calendar.owner_action',
});

/// The top page of Einstellungen. Its tiles are the groups, and a module's group is not
/// a slot but the map of `settings_groups.dart`: its modules are found by the groups
/// that disappear with a module (see `derivedSettingsModules` in module_screens.dart).
const settingsScreen = ModuleScreen('settings', {});

/// Every screen that has pictures, in the order of the report.
const moduleScreens = [
  wallScreen,
  wallChildScreen,
  todayScreen,
  kidTodayScreen,
  kidSimpleScreen,
  navBarScreen,
  navRailScreen,
  settingsScreen,
  searchScreen,
  newEventScreen,
  eventEditorScreen,
  eventEditorTripScreen,
];

/// Slots no screen above draws, and why. A slot that is in neither this list nor a
/// screen fails module_matrix_test.dart, so a new slot is decided on purpose.
const slotsWithoutPicture = {
  'board.idle':
      'what covers the wall after minutes without a touch (the slideshow), not '
      'the wall as it stands',
  'calendar.fab':
      'buttons of the calendar page, which is not one of the issue\'s screens',
  'calendar.file_destination': 'the page that takes a calendar file',
  'calendar.occurrence_open': 'a tap on an appointment, no picture',
  'holidays.changed': 'the holidays page, no picture of its own here',
  'holidays.schools': 'the holidays page, no picture of its own here',
  'kid.day_busy': 'only decides whether an empty day says "nothing"',
  'kid.listen': 'listens for a reward on another device, draws nothing',
  'kid.shopping_offered': 'decides whether the shopping list is offered at all',
  'meals.day': 'the meal plan page',
  'meals.entry_mark': 'the meal plan page',
  'meals.week_header': 'the meal plan page',
  'photos.sets':
      'the sets other modules add to the pictures of the day, no screen',
  'reminders.morning': 'local notifications, draws nothing',
  'reminders.planner': 'local notifications, draws nothing',
  'services.page': 'the page of the opt-in services',
  'settings.serverLeave': 'steps of leaving a server, draws nothing',
  'settings.tile': 'rows on the groups\' pages, not on the top page',
  'today.refresh': 'what a pull-down refreshes, draws nothing',
};

/// Modules a new family has off (their switch `module.<id>` defaults to false), marked
/// "default off: pictured against two backgrounds", with the reason. Such a module is
/// not in the combinations of a screen: every picture of the combinations shows it off
/// (a file name lists the modules that are on, so its absence means off), and each
/// screen it shows on gets [backgroundPictures] in addition, with it on against the
/// screen's other modules all on and all off. A screen's pictures do not double for it.
/// module_matrix_test.dart checks that the marked modules are exactly those whose switch
/// defaults to off.
const picturedAgainstTwoBackgrounds = {
  'pocket_money':
      'off by default for every family, new ones too (specs/31); a family that '
      'switches it on keeps its other choices',
  'photos':
      'off by default for every family (specs/32): nothing shows before a '
      'guardian connects the family\'s photo library',
};

/// One picture of a screen: the modules that are on, the theme and the language.
class ModulePicture {
  const ModulePicture(this.on, {this.dark = false, this.english = false});

  final Set<String> on;
  final bool dark;
  final bool english;

  /// `__dark`, `__en` or nothing: the end of the file name.
  String get variant => dark
      ? '__dark'
      : english
      ? '__en'
      : '';

  /// The file name without `.png`.
  String name(String screenId) => '${screenId}__${subsetName(on)}$variant';
}

/// The modules of [shown] that are pictured in every combination: all but the marked.
Set<String> combinedModules(Set<String> shown) =>
    shown.difference(picturedAgainstTwoBackgrounds.keys.toSet());

/// The pictures that show a marked module [module] of a screen whose other modules are
/// [combined]: on with all of them on, and on alone; both also dark and in English.
List<ModulePicture> backgroundPictures(String module, Set<String> combined) => [
  for (final on in [
    {...combined, module},
    {module},
  ]) ...[
    ModulePicture(on),
    ModulePicture(on, dark: true),
    ModulePicture(on, english: true),
  ],
];

/// Every picture of a screen that shows the modules [shown]: every combination of its
/// ordinary modules (German, light; all on and none also dark and English), with the
/// marked modules off, then for each marked module [backgroundPictures]. Unique by name.
List<ModulePicture> modulePictures(Set<String> shown) {
  final combined = combinedModules(shown);
  final pictures = <String, ModulePicture>{};
  void add(ModulePicture p) => pictures.putIfAbsent(p.name(''), () => p);
  for (final on in subsetsOf(combined)) {
    add(ModulePicture(on));
  }
  for (final on in [combined, <String>{}]) {
    add(ModulePicture(on, dark: true));
    add(ModulePicture(on, english: true));
  }
  for (final module
      in shown.intersection(picturedAgainstTwoBackgrounds.keys.toSet()).toList()
        ..sort()) {
    backgroundPictures(module, combined).forEach(add);
  }
  return pictures.values.toList();
}

/// The ids of the modules of [modules] that contribute to any of [slots].
Set<String> modulesInSlots(
  Iterable<FamilyModule> modules,
  Set<String> slots,
) => {
  for (final module in modules)
    if (module.contributions.any((c) => slots.contains(c.slot.name))) module.id,
};

/// The modules that show on [screen], from the modules the app has.
Set<String> derivedModules(ModuleScreen screen) => {
  ...modulesInSlots(familyModules, screen.slots),
  ...screen.data.keys,
};

/// Every module of the app, sorted.
List<String> get allModuleIds => [for (final m in familyModules) m.id]..sort();

/// Every subset of [ids] (2^n of them), the empty one first, in the order of a binary
/// counter over the sorted ids.
List<Set<String>> subsetsOf(Iterable<String> ids) {
  final sorted = ids.toList()..sort();
  return [
    for (var mask = 0; mask < 1 << sorted.length; mask++)
      {
        for (var i = 0; i < sorted.length; i++)
          if (mask & (1 << i) != 0) sorted[i],
      },
  ];
}

/// `none` or the sorted ids joined by `+`: the part of a golden's file name that says
/// which modules are on.
String subsetName(Set<String> on) =>
    on.isEmpty ? 'none' : (on.toList()..sort()).join('+');

/// The family's switches for a picture: the modules of [shown] are on or off as in
/// [on]; every other module stays as a new family has it (it does not show on the
/// screen, so it must not matter): on, and a module marked in
/// [picturedAgainstTwoBackgrounds] off.
Map<String, bool> switchesFor(Set<String> shown, Set<String> on) => {
  for (final id in picturedAgainstTwoBackgrounds.keys) id: false,
  for (final id in shown) id: on.contains(id),
};

/// The family's switches with only the modules of [on] on, among all modules.
Map<String, bool> allSwitches(Set<String> on) => {
  for (final id in allModuleIds) id: on.contains(id),
};

/// The names of the slots the app declares, read from the source: `ModuleSlot<...>(
/// 'name')` in `lib/`. Tests run with the app's directory as the working directory.
Set<String> declaredSlotNames() {
  final names = <String>{};
  final declaration = RegExp(
    r"ModuleSlot<[^;]*?>\(\s*'([a-zA-Z_.]+)'",
    multiLine: true,
    dotAll: true,
  );
  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    if (file.path.endsWith('core/modules/family_module.dart')) continue;
    for (final match in declaration.allMatches(file.readAsStringSync())) {
      names.add(match.group(1)!);
    }
  }
  return names;
}
