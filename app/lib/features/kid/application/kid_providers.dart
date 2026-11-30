import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/kid/application/kid_logic.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';

/// The destinations of the kid register (specs/09 "Screens by register"): "Mein Tag" and
/// the family are the kid home's own, the others come from the modules that fill them
/// ([kidTabSlot]); which of them a family has says [kidTabsProvider].
enum KidTab {
  today,
  school,
  points,
  shopping,
  family;

  /// Whose things these tabs show. Shopping and family are for everyone, so they open
  /// without an acting child.
  bool get needsPerson => this != shopping && this != family;

  /// The kid home's own tabs, there whatever the modules are.
  bool get isCore => this == today || this == family;
}

/// The tabs this family's children see: the kid home's own, and each a module that is on
/// fills and offers (the shopping list only where a guardian switched it on for
/// children, `household.kid_shopping`).
final kidTabsProvider = Provider<List<KidTab>>((ref) {
  final pages = ref.watch(kidTabPagesProvider);
  bool offered(KidTab tab) {
    if (tab.isCore) return true;
    final page = pages[tab];
    return page != null && (page.offered?.call(ref) ?? true);
  }

  return [
    for (final tab in KidTab.values)
      if (offered(tab)) tab,
  ];
});

class KidTabNotifier extends Notifier<KidTab> {
  @override
  KidTab build() => KidTab.today;

  bool _cameBack = false;

  void select(KidTab tab) {
    // Back on "Mein Tag" from another tab: Wusel hops in (specs/25 "Wusel on the
    // move"), but not on the first open, where it waves.
    if (tab == KidTab.today && state != KidTab.today) _cameBack = true;
    state = tab;
  }

  /// Whether "Mein Tag" was just chosen from another tab; asking answers once.
  bool takeCameBack() {
    final back = _cameBack;
    _cameBack = false;
    return back;
  }
}

final kidTabProvider = NotifierProvider<KidTabNotifier, KidTab>(
  KidTabNotifier.new,
);

/// Today at local midnight. Changes only when the day does, so watching it does not
/// rebuild every second.
final kidTodayProvider = Provider<DateTime>(
  (ref) => ref.watch(nowProvider.select(kidDayOf)),
);

/// Minutes since midnight, changing once a minute: drives the "current lesson".
final kidMinutesProvider = Provider<int>(
  (ref) => ref.watch(nowProvider.select((now) => now.hour * 60 + now.minute)),
);

/// The warm meals of [day] (local midnight): from the week board while the day is in
/// its week, else from the board of the day's own week, which a child's look ahead
/// reaches on a Friday. Empty while that board loads or when it cannot be read.
final kidMealsProvider = Provider.autoDispose.family<List<BoardMeal>, DateTime>(
  (ref, day) {
    List<BoardMeal>? on(WeekBoard? board) =>
        board?.days.where((d) => d.date == day).firstOrNull?.meals;
    final board = ref.watch(boardProvider).board;
    if (board == null) return const [];
    final here = on(board);
    if (here != null) return here;
    final monday = DateTime(day.year, day.month, day.day - (day.weekday - 1));
    return on(ref.watch(boardWeekProvider(monday)).value) ?? const [];
  },
);
