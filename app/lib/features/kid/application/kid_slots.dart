import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';

// The places where modules add to the kid register (ADR-024): the tabs of the kid home,
// the pages a card of the simple view opens, and the parts of a child's day on "Mein Tag"
// and in the simple view. The kid pages read them with `ref.slot(...)` and name no
// module; a module that is off adds nothing. The order of a day's parts is fixed by the
// pages (specs/09 "The simple view"): where core parts and modules' parts take turns,
// each gap between core parts is a slot of its own.

/// A child's day as the parts that modules add to its page see it.
class KidDay {
  const KidDay({
    required this.member,
    required this.day,
    required this.isToday,
    required this.simple,
    required this.range,
    required this.balanceKey,
    required this.cheers,
    required this.heldBalance,
    required this.open,
  });

  /// The acting child.
  final Member member;
  String get actor => member.id;

  /// The day on the page (local midnight).
  final DateTime day;
  final bool isToday;

  /// The simple view of a child under twelve (specs/09 "The simple view"); otherwise
  /// "Mein Tag" of the kid home.
  final bool simple;

  /// The days the page reads in one call: on "Mein Tag" today and tomorrow, in the
  /// simple view the child's days and the one after.
  final (DateTime, DateTime) range;

  /// Where a coin lands: the balance beside the greeting.
  final GlobalKey balanceKey;

  /// Counts the finished lists of this visit: the greeting's Wusel cheers for each.
  final ValueNotifier<int> cheers;

  /// The balance the greeting shows while Wusel carries a coin home; null for the
  /// current one.
  final ValueNotifier<int?> heldBalance;

  /// Opens another destination: a tab of the kid home, a page of the simple view.
  final ValueChanged<KidTab> open;
}

/// Some of a child's page: the widgets it adds at its place, none for nothing.
/// [ref] is the page's, so a part may read what decides whether it is there.
typedef KidDayPart = List<Widget> Function(
  BuildContext context,
  WidgetRef ref,
  KidDay day,
);

/// What the child has, beside the greeting: the points. At most one.
const kidBalanceSlot = ModuleSlot<Widget Function(KidDay day)>('kid.balance');

/// What a module tells the greeting, and what keeps Wusel waiting.
const kidGreetingNewsSlot =
    ModuleSlot<
      KidGreetingNews Function(
        BuildContext context,
        WidgetRef ref,
        String actor,
      )
    >('kid.greeting_news');

/// What a module listens for while a child's page is open (a reward approved on
/// another device). Called from the page's build.
const kidListenSlot = ModuleSlot<void Function(WidgetRef ref, String actor)>(
  'kid.listen',
);

/// Under the greeting, on "Mein Tag" and in the simple view: a new badge, the
/// family's moments.
const kidUnderGreetingSlot = ModuleSlot<KidDayPart>('kid.under_greeting');

/// "Mein Tag" between the greeting's notes and the meal: the chores, what the child
/// looks forward to, school.
const kidTodaySectionsSlot = ModuleSlot<KidDayPart>('kid.today_sections');

/// The simple view under the day buttons: today's chores.
const kidSimpleLeadSlot = ModuleSlot<KidDayPart>('kid.simple_lead');

/// The simple view before the appointments: school.
const kidSimpleBeforeEventsSlot = ModuleSlot<KidDayPart>(
  'kid.simple_before_events',
);

/// Right after the meal, on "Mein Tag" and in the simple view: the child's wish.
const kidAfterMealSlot = ModuleSlot<KidDayPart>('kid.after_meal');

/// The end of the simple view's day: the shopping list.
const kidSimpleEndSlot = ModuleSlot<KidDayPart>('kid.simple_end');

/// Whether a module has something for the child on a day ahead (school, things to
/// pack), so the simple view does not say the day is empty; null while it loads.
const kidDayBusySlot = ModuleSlot<bool? Function(WidgetRef ref, KidDay day)>(
  'kid.day_busy',
);

/// A tab of the kid home that a module fills.
typedef KidTabPage = ({
  KidTab tab,

  /// Whether the tab is offered; always when null.
  bool Function(Ref ref)? offered,

  /// The page for the acting child; [actor] is null only for a tab that needs nobody
  /// ([KidTab.needsPerson]).
  Widget Function(String? actor) build,
});

const kidTabSlot = ModuleSlot<KidTabPage>('kid.tab');

/// What a card of the simple view opens, inside the home.
typedef KidSimpleOpen = ({
  Member member,

  /// The child's days and the one in view.
  List<DateTime> days,
  int day,
  ValueChanged<int> onDay,

  /// Back to the child's days.
  VoidCallback onBack,
});

/// A page of the simple view that a module fills.
typedef KidSimplePage = ({
  KidTab tab,

  /// Whether the page can be open; always when null.
  bool Function(WidgetRef ref)? offered,
  Widget Function(KidSimpleOpen open) build,
});

const kidSimplePageSlot = ModuleSlot<KidSimplePage>('kid.simple_page');

/// A badge earned in the last two days, for the greeting.
typedef KidBadgeNews = ({
  String id,
  String title,

  /// Plays the badge's sound, once per badge, when the greeting names it.
  VoidCallback announce,
});

/// A countdown, as Wusel says it: "Herbstferien" and "noch 3× schlafen".
typedef KidCountdownNews = ({String title, String when});

/// What a module adds to the greeting (specs/25 "Where Wusel appears"). Each is read
/// only when the greeting needs it, so nothing is fetched for a line not said.
class KidGreetingNews {
  const KidGreetingNews({
    this.loading,
    this.badge,
    this.tradition,
    this.school,
    this.countdown,
  });

  /// Whether the module's part of the day still loads: Wusel thinks after a while.
  final bool Function()? loading;
  final KidBadgeNews? Function()? badge;

  /// Today's tradition ("Pizza-Freitag").
  final String? Function()? tradition;

  /// Today's school, for the first lesson.
  final SchoolDay? Function()? school;

  /// The nearest thing the child looks forward to.
  final KidCountdownNews? Function()? countdown;
}

/// All the modules' news, merged: the first that has something says it.
extension KidGreetingNewsList on List<KidGreetingNews> {
  bool get loading => any((n) => n.loading?.call() ?? false);

  T? _first<T>(T? Function()? Function(KidGreetingNews news) of) {
    for (final news in this) {
      if (of(news)?.call() case final value?) return value;
    }
    return null;
  }

  KidBadgeNews? get badge => _first((n) => n.badge);
  String? get tradition => _first((n) => n.tradition);
  SchoolDay? get school => _first((n) => n.school);
  KidCountdownNews? get countdown => _first((n) => n.countdown);
}

/// The parts of [slot] for [day], in order.
List<Widget> kidParts(
  BuildContext context,
  WidgetRef ref,
  ModuleSlot<KidDayPart> slot,
  KidDay day,
) => [for (final part in ref.slot(slot)) ...part(context, ref, day)];

/// The kid home's tabs that modules fill, by tab: offered or not.
final kidTabPagesProvider = Provider<Map<KidTab, KidTabPage>>(
  (ref) => {for (final page in ref.slot(kidTabSlot)) page.tab: page},
);
