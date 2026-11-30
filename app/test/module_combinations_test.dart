// All 512 combinations of the nine modules, in every register, without pictures
// (issue #355, ADR-024): the app builds each register without an exception, a module
// that is off leaves no part of it (found by the widgets and keys the shell tests use),
// and a module that is on shows its part. The registers: the adult phone and the adult
// rail (Heute and the navigation), the top page of Einstellungen on the phone, the kid
// home ("Mein Tag" and its tabs), the simple view, and the wall.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/board/ui/board_footer.dart';
import 'package:wuselwall/features/board/ui/board_header.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/meals/ui/board_meal_row.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';
import 'package:wuselwall/features/rituals/ui/ritual_cards.dart';
import 'package:wuselwall/features/school/ui/kid_school.dart';
import 'package:wuselwall/features/shopping/ui/wall_shopping.dart';
import 'package:wuselwall/features/tasks/ui/approvals_card.dart';
import 'package:wuselwall/features/tasks/ui/board_open_tasks.dart';
import 'package:wuselwall/features/tasks/ui/kid_chores.dart';
import 'package:wuselwall/features/today/ui/today_page.dart';
import 'package:wuselwall/features/trips/ui/trip_today_card.dart';

import 'support/fakes.dart';
import 'support/module_matrix.dart';
import 'support/module_world.dart';

final _de = lookupAppLocalizations(const Locale('de'));

/// The modules that have a tab on the adult home; Heute and the calendar are core.
const _tabModules = {'school', 'tasks', 'meals', 'shopping'};

final _todayParts = <String, List<Finder>>{
  'tasks': [find.byType(ApprovalsCard)],
  'meals': [find.text(_de.todayMealTitle)],
  'shopping': [find.text(_de.todayShoppingTitle)],
  'trips': [find.byType(TripTodayCard)],
  'rituals': [find.byType(RitualCards)],
  'school': [find.text(_de.todayStartSchool)],
  // Anna's request among a guardian's notices (specs/31).
  'pocket_money': [find.text(_de.pocketMoneyNoticeDecide)],
};

/// The groups of the top page of Einstellungen that belong to a module.
final _settingsParts = <String, List<Finder>>{
  'pocket_money': [find.text(_de.modulePocketMoneyName)],
};

// Parts that show through the screen's own data, not a slot: the meal line in Wusel's
// greeting and the meal card (a child's day), the school spans and the meal in the
// wall's rows and next-up line.
final _kidParts = <String, List<Finder>>{
  'meals': [find.textContaining('Nudeln')],
  'tasks': [find.byType(KidTasksSection), find.byType(KidPointsBalance)],
  'school': [find.byType(KidSchoolSection)],
  'rituals': [find.byType(KidCountdowns), find.byType(KidWishCard)],
  'pocket_money': [find.byKey(const ValueKey('kid-money-tile'))],
};

final _simpleParts = <String, List<Finder>>{
  'meals': [find.textContaining('Nudeln')],
  'tasks': [find.byType(KidTasksSection)],
  'school': [find.byType(KidSimpleSchool)],
  'shopping': [find.byKey(const ValueKey('kid-simple-shopping'))],
  'rituals': [find.byType(KidWishCard)],
  // The large tile and a parent's answer to Lena's request.
  'pocket_money': [
    find.byKey(const ValueKey('kid-money-tile')),
    find.byKey(const ValueKey('kid-money-decision')),
  ],
};

final _wallParts = <String, List<Finder>>{
  'school': [find.textContaining('11:45')],
  'tasks': [find.byType(BoardOpenTasksTile)],
  'shopping': [find.byType(BoardShoppingTile)],
  'meals': [find.byType(MealRow), find.textContaining('Nudeln')],
  'rituals': [find.byType(BoardCountdowns)],
};

/// The parts of the modules that are off are not there; those of the modules that are on
/// are.
void _expectParts(
  Map<String, List<Finder>> parts,
  Set<String> on,
  String where,
) {
  for (final MapEntry(key: id, value: finders) in parts.entries) {
    for (final finder in finders) {
      expect(
        finder,
        on.contains(id) ? findsWidgets : findsNothing,
        reason: '$where: $id is ${on.contains(id) ? 'on' : 'off'}',
      );
    }
  }
}

/// The labels of the adult home's destinations, on the bar or the rail.
List<String> _destinations(WidgetTester t) {
  final rail = find.byType(NavigationRail);
  if (rail.evaluate().isNotEmpty) {
    return [
      for (final d in t.widget<NavigationRail>(rail).destinations)
        (d.label as Text).data ?? '',
    ];
  }
  return [
    for (final d in t.widgetList<NavigationDestination>(
      find.byType(NavigationDestination),
    ))
      d.label,
  ];
}

void main() {
  for (final on in subsetsOf(allModuleIds)) {
    testWidgets('modules on: ${subsetName(on)}', (t) async {
      final switches = allSwitches(on);
      final tabs = 2 + on.intersection(_tabModules).length;

      Future<void> register(
        String name,
        Future<ProviderContainer> Function() pump,
        void Function() check,
      ) async {
        final container = await pump();
        expect(t.takeException(), isNull, reason: '$name builds');
        check();
        expect(t.takeException(), isNull, reason: '$name after the checks');
        await unmountApp(t, container);
      }

      Future<ProviderContainer> world({
        required Size size,
        DeviceInfo? current,
      }) => pumpWorld(t, switches: switches, size: size, current: current);

      await register(
        'adult phone',
        () => world(size: const Size(390, 3000)),
        () {
          expect(find.byType(TodayPage), findsOneWidget);
          _expectParts(_todayParts, on, 'Heute');
          expect(find.byType(NavigationBar), findsOneWidget);
          expect(_destinations(t), hasLength(tabs), reason: 'the bar');
        },
      );

      await register('Einstellungen', () async {
        final c = await world(size: const Size(390, 2000));
        await goTo(t, c, Routes.settings);
        return c;
      }, () => _expectParts(_settingsParts, on, 'Einstellungen'));

      await register(
        'adult rail',
        () => world(size: const Size(1280, 2400)),
        () {
          expect(find.byType(TodayPage), findsOneWidget);
          _expectParts(_todayParts, on, 'Heute on the rail');
          expect(find.byType(NavigationRail), findsOneWidget);
          expect(_destinations(t), hasLength(tabs), reason: 'the rail');
        },
      );

      await register(
        'kid home',
        () async {
          final c = await world(
            size: const Size(390, 3000),
            current: kidTablet(),
          );
          await chooseChild(t, anna);
          return c;
        },
        () {
          _expectParts(_kidParts, on, 'Mein Tag');
          final kidTabs =
              2 + on.intersection({'school', 'tasks', 'shopping'}).length;
          expect(
            t.widgetList<NavigationDestination>(
              find.byType(NavigationDestination),
            ),
            hasLength(kidTabs),
            reason: 'the kid home\'s tabs',
          );
        },
      );

      await register('simple view', () async {
        final c = await world(
          size: const Size(390, 3000),
          current: kidTablet(),
        );
        await chooseChild(t, lena);
        return c;
      }, () => _expectParts(_simpleParts, on, 'the simple view'));

      await register(
        'wall',
        () => world(size: const Size(1280, 800), current: wallDevice()),
        () {
          expect(find.byType(BoardHeader), findsOneWidget);
          expect(find.byType(BoardFooter), findsOneWidget);
          _expectParts(_wallParts, on, 'the wall');
          // Pocket money adds nothing to the wall as it stands.
          expect(find.byKey(const ValueKey('kid-money-wall')), findsNothing);
          expect(find.byKey(const ValueKey('kid-money-tile')), findsNothing);
        },
      );
    });
  }
}
