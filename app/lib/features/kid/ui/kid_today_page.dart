import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/connectivity/connectivity_provider.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/calendar/domain/calendar_models.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/kid/application/kid_logic.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/kid/ui/kid_birthday.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';
import 'package:wuselwall/features/wusel/ui/family_wusel.dart';
import 'package:wuselwall/features/wusel/ui/wusel_lines.dart';

/// "Mein Tag": the acting child's day. Chores as big cards that tick with a coin flying
/// to the balance; then today's lessons, tonight's meal and today's appointments. What
/// is not the calendar's or the meal's comes from the modules that are on, through the
/// slots of [KidDay] (ADR-024).
class KidTodayPage extends ConsumerStatefulWidget {
  const KidTodayPage({required this.member, super.key});

  final Member member;

  @override
  ConsumerState<KidTodayPage> createState() => _KidTodayPageState();
}

class _KidTodayPageState extends ConsumerState<KidTodayPage> {
  /// Anchors the coin's flight and keeps the pill's state (its count) across rebuilds.
  final _balanceKey = GlobalKey();

  /// Counts the finished lists of this visit: the greeting's Wusel cheers for each.
  final _cheers = ValueNotifier<int>(0);

  /// The balance the pill shows while Wusel carries a coin home: it counts up when
  /// the coin lands, not when the server answers (specs/25 "Wusel on the move").
  final _heldBalance = ValueNotifier<int?>(null);

  /// Whether this visit came from another tab: Wusel hops in.
  late final bool _cameBack = ref.read(kidTabProvider.notifier).takeCameBack();

  @override
  void dispose() {
    _cheers.dispose();
    _heldBalance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final colors = context.ww.member(member.color);
    final today = ref.watch(kidTodayProvider);
    for (final listen in ref.slot(kidListenSlot)) {
      listen(ref, member.id);
    }
    final day = KidDay(
      member: member,
      day: today,
      isToday: true,
      simple: false,
      range: (today, kidTomorrowOf(today)),
      balanceKey: _balanceKey,
      cheers: _cheers,
      heldBalance: _heldBalance,
      open: (tab) => ref.read(kidTabProvider.notifier).select(tab),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Tokens.space4,
        Tokens.space4,
        Tokens.space4,
        Tokens.space8,
      ),
      children: [
        KidGreeting(
          member: member,
          tint: colors.tint,
          ink: colors.ink,
          onInk: colors.onInk,
          balance: ref.slot(kidBalanceSlot).firstOrNull?.call(day),
          cheers: _cheers,
          enter: _cameBack,
        ),
        // A new badge, the family's moments (specs/27).
        ...kidParts(context, ref, kidUnderGreetingSlot, day),
        // The chores, what the child looks forward to, school.
        ...kidParts(context, ref, kidTodaySectionsSlot, day),
        const SizedBox(height: Tokens.space4),
        KidMealCard(day: today),
        ...kidParts(context, ref, kidAfterMealSlot, day),
        KidEventsSection(actor: member.id, day: today),
      ],
    );
  }
}

/// The warm meals of [day], and on another day than today plainly "Dinner: …". The
/// week board has this week; a day of the next one comes from that week's board.
class KidMealCard extends ConsumerWidget {
  const KidMealCard({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isToday = day == ref.watch(kidTodayProvider);
    final meals = ref.watch(kidMealsProvider(day));
    if (meals.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return KidCard(
      child: Row(
        children: [
          const Icon(Icons.restaurant_rounded, size: 40),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lunch, then dinner, when both are warm.
                for (final meal in meals)
                  Text(
                    switch ((meal.slot, meal.title)) {
                      (MealSlot.dinner, final String dish) when isToday =>
                        l10n.kidMealDinner(dish),
                      (MealSlot.lunch, final String dish) when isToday =>
                        l10n.kidMealLunch(dish),
                      (MealSlot.dinner, final String dish) =>
                        l10n.todayMealLine(l10n.mealsSlotDinner, dish),
                      (MealSlot.lunch, final String dish) => l10n.todayMealLine(
                        l10n.mealsSlotLunch,
                        dish,
                      ),
                      (MealSlot.dinner, null) when isToday =>
                        l10n.kidMealNoneDinner,
                      (MealSlot.lunch, null) when isToday =>
                        l10n.kidMealNoneLunch,
                      // Another day has no "heute Abend": the slot by its name.
                      (MealSlot.dinner, null) => l10n.todayMealLine(
                        l10n.mealsSlotDinner,
                        l10n.kidMealNotPlanned,
                      ),
                      (MealSlot.lunch, null) => l10n.todayMealLine(
                        l10n.mealsSlotLunch,
                        l10n.kidMealNotPlanned,
                      ),
                    },
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The appointments the child attends on [day], under their title. Presence (who is at
/// work) is not one. A day without appointments shows nothing, not an empty card.
///
/// Today's list lets go of what ended more than an hour ago, and from the afternoon,
/// once nothing of today is still to come, tomorrow's appointments follow under their
/// own title (specs/09 "What a child sees"), where the family lets children look ahead.
class KidEventsSection extends ConsumerWidget {
  const KidEventsSection({
    required this.actor,
    required this.day,
    this.title,
    super.key,
  });

  final String actor;
  final DateTime day;

  /// The heading; "Meine Termine heute" unless the page names the day itself.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isToday = day == ref.watch(kidTodayProvider);
    final minutes = isToday ? ref.watch(kidMinutesProvider) : null;
    final window = ref.watch(occurrencesProvider((from: day, to: day)));
    return AsyncValueView<OccurrenceWindow>(
      value: window,
      onRetry: () => ref.invalidate(occurrencesProvider((from: day, to: day))),
      data: (w) {
        final list = kidEventsFor(
          w.occurrences,
          actor,
          day,
          minutesNow: minutes,
        );
        final ahead =
            minutes != null &&
            kidLooksToTomorrow(list, day, minutes) &&
            ref.watch(childSwitchProvider(kidCalendarKey));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (list.isNotEmpty)
              _EventList(title: title ?? l10n.kidEventsTitle, list: list),
            if (ahead) _TomorrowEvents(actor: actor, day: kidTomorrowOf(day)),
          ],
        );
      },
    );
  }
}

/// Tomorrow's appointments under today's, as a look ahead. Nothing while they load,
/// when they cannot be read or when there are none: today's page stays today's.
class _TomorrowEvents extends ConsumerWidget {
  const _TomorrowEvents({required this.actor, required this.day});

  final String actor;
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = ref.watch(occurrencesProvider((from: day, to: day))).value;
    if (window == null) return const SizedBox.shrink();
    final list = kidEventsFor(window.occurrences, actor, day);
    if (list.isEmpty) return const SizedBox.shrink();
    return KeyedSubtree(
      key: const ValueKey('kid-events-tomorrow'),
      child: _EventList(title: context.l10n.kidEventsTomorrowTitle, list: list),
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList({required this.title, required this.list});

  final String title;
  final List<Occurrence> list;

  @override
  Widget build(BuildContext context) {
    // When one card has a picture, the others keep its place, so the titles line up.
    final anyPicture = list.any((o) => eventIconAsset(o.iconKey) != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KidSectionTitle(title),
        for (final o in list)
          Padding(
            padding: const EdgeInsets.only(bottom: Tokens.space2),
            child: KidEventCard(occurrence: o, pictureSlot: anyPicture),
          ),
      ],
    );
  }
}

/// One appointment as a kid card: its picture where it has one, the time, the title
/// and the place.
class KidEventCard extends StatelessWidget {
  const KidEventCard({
    required this.occurrence,
    this.pictureSlot = false,
    super.key,
  });

  final Occurrence occurrence;

  /// Keeps the picture's place when this appointment has none, so its time lines up
  /// with the cards of the same day that have one.
  final bool pictureSlot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final o = occurrence;
    final picture = eventIconAsset(o.iconKey);
    return KidCard(
      child: Row(
        children: [
          if (picture != null) ...[
            ExcludeSemantics(child: EmojiPicture(picture, size: 40)),
            const SizedBox(width: Tokens.space3),
          ] else if (pictureSlot)
            const SizedBox(width: 40 + Tokens.space3),
          // The time's own column, so the titles of a day line up; a gap after it,
          // since "3:30 PM" fills the column.
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 104),
            child: Text(
              o.localStarts == null
                  ? l10n.kidAllDay
                  : context.time(o.localStarts!),
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: Tokens.fontNumeric,
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (o.location != null)
                  Text(o.location!, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The top of "Mein Tag": Wusel waves and greets the child by name, with the points
/// beside it (specs/25 "Where Wusel appears"). At night Wusel sleeps. Without Wusel
/// (switched off) it is the child's initial and the plain greeting, as before.
class KidGreeting extends ConsumerStatefulWidget {
  const KidGreeting({
    required this.member,
    required this.tint,
    required this.ink,
    required this.onInk,
    required this.balance,
    required this.cheers,
    this.enter = false,
    super.key,
  });

  final Member member;
  final Color tint;
  final Color ink;
  final Color onInk;

  /// The points beside the greeting; none without them.
  final Widget? balance;

  /// The finished lists of this visit: Wusel cheers at home for each.
  final ValueNotifier<int> cheers;

  /// Wusel hops in from the lower edge (back from another tab).
  final bool enter;

  @override
  ConsumerState<KidGreeting> createState() => _KidGreetingState();
}

class _KidGreetingState extends ConsumerState<KidGreeting> {
  /// The hello, picked once per visit so a rebuild does not change its words.
  String? _hello;

  /// Whether [_hello] was picked for the night: a new one when the night begins or
  /// ends.
  bool? _helloAtNight;

  /// Runs while the day loads or the device is offline. Wusel thinks only once it has
  /// fired (specs/25: "only after 2 s"), so a quick load never shows a thinking Wusel.
  Timer? _waitTimer;
  bool _thinking = false;

  /// Whether this visit has asked for the birthday's full screen.
  bool _birthdayAsked = false;

  @override
  void initState() {
    super.initState();
    widget.cheers.addListener(_onCheer);
  }

  void _onCheer() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.cheers.removeListener(_onCheer);
    _waitTimer?.cancel();
    super.dispose();
  }

  /// Starts the wait when [waiting] begins and forgets it when it ends.
  void _followWait(bool waiting) {
    if (waiting == (_waitTimer != null || _thinking)) return;
    _waitTimer?.cancel();
    _waitTimer = null;
    _thinking = false;
    if (!waiting) return;
    _waitTimer = Timer(kidThinkAfter, () {
      if (!mounted) return;
      setState(() {
        _waitTimer = null;
        _thinking = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final member = widget.member;
    final night = ref.watch(nightProvider);
    final today = ref.watch(kidTodayProvider);
    final title = Theme.of(context).textTheme.headlineSmall
        ?.copyWith(fontWeight: FontWeight.w800);
    final Widget Function(bool stacked) greeting;
    // The child's own birthday: Wusel cheers in the party hat (specs/25), where the
    // household keeps the birthday ambience on.
    final birthday =
        ref
            .watch(birthdaysTodayMembersProvider)
            .any((m) => m.id == member.id) &&
        ref.watch(ambienceProvider.select((a) => a.birthdays.isNotEmpty));
    // A quiet Wusel still comes for the special day, held still.
    final special = birthday && !night;
    if (special && !_birthdayAsked) {
      // The first open of the day: the full screen, once per device (specs/25).
      _birthdayAsked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          showKidBirthdayOnce(context, ref, member: member, today: today),
        );
      });
    }
    final presence = ref.watch(lighterDayProvider).wusel;
    final present =
        presence == WuselPresence.lively ||
        (presence == WuselPresence.quiet && special);

    // What the modules that are on tell the greeting (ADR-024).
    final news = [
      for (final news in ref.slot(kidGreetingNewsSlot))
        news(context, ref, member.id),
    ];
    // Offline (no network, or the board's last refresh failed, as on the wall) or the
    // day's chores still loading: after 2 s Wusel thinks instead of waving.
    final offline =
        ref.watch(connectivityProvider).value == false ||
        ref.watch(boardProvider.select((s) => s.isStale));
    final loading = news.loading;
    _followWait(offline || loading);
    final thinking = _thinking && !night && presence == WuselPresence.lively;

    if (_helloAtNight != night) {
      _hello = null;
      _helloAtNight = night;
    }
    if (present) {
      final hello = _hello ??= night
          ? l10n.wuselHelloNight(member.displayName)
          : WuselLines.pick(
              l10n,
              WuselLines.helloAt(DateTime.now()),
              name: member.displayName,
            );
      // A badge earned in the last two days: the greeting's Wusel holds up the star
      // (specs/25 `proud`) and names it.
      final badge = news.badge;
      // After the hello, the day's first useful fact (specs/25).
      final fact = night || thinking
          ? null
          : kidFirstFact<KidCountdownNews>(
              ownBirthday: birthday,
              newBadge: badge?.title,
              minutesNow: ref.watch(kidMinutesProvider),
              tradition: news.tradition,
              school: news.school,
              meal: ref.watch(
                boardProvider.select(
                  (s) => s.board?.days
                      .where((d) => d.date == today)
                      .firstOrNull
                      ?.meal,
                ),
              ),
              countdown: news.countdown,
            );
      final line = thinking
          ? (offline ? l10n.wuselOffline : l10n.wuselWaiting)
          : fact == null
          ? hello
          : '$hello ${_factLine(l10n, fact)}';
      if (fact is KidBadgeFact && badge != null) badge.announce();
      final cheers = widget.cheers.value;
      greeting = (stacked) => WuselSays(
        line: line,
        pose: night
            ? WuselPose.sleep
            : thinking
            ? WuselPose.think
            : birthday || cheers > 0
            ? WuselPose.cheer
            : badge != null
            ? WuselPose.proud
            : WuselPose.wave,
        // Each finished list cheers again; a new badge is held up again.
        moment: (cheers, badge?.id),
        outfit: special ? WuselOutfit.party : null,
        quietAllowed: special,
        // On a phone a little smaller, so the chores come into view sooner.
        size: stacked ? 72 : 88,
        tappable: true,
        style: stacked
            ? Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)
            : title,
        // The home Wusel travels from (specs/25 "Wusel on the move").
        home: true,
        enter: widget.enter,
        // On a phone Wusel and the points share a row above a full-width bubble.
        stacked: stacked,
        trailing: stacked ? widget.balance : null,
      );
    } else {
      greeting = (_) => Row(
        children: [
          ExcludeSemantics(
            // The initial is decoration: the greeting already names the child.
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.ink,
                shape: BoxShape.circle,
              ),
              child: Text(
                member.initial,
                // A fixed circle keeps its letter's size (see MemberAvatar).
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: Tokens.fontUi,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: widget.onInk,
                ),
              ),
            ),
          ),
          const SizedBox(width: Tokens.space3),
          Flexible(
            child: Text(l10n.kidGreeting(member.displayName), style: title),
          ),
        ],
      );
    }
    Widget keyed({required bool stacked}) => KeyedSubtree(
      key: const ValueKey('kid-greeting'),
      child: greeting(stacked),
    );
    return Container(
      padding: const EdgeInsets.all(Tokens.space4),
      decoration: BoxDecoration(
        color: widget.tint,
        borderRadius: BorderRadius.circular(KidCard.radius),
      ),
      // On a phone the line needs the width: Wusel and the points share a row
      // above the bubble (or, without Wusel, the points go below the line).
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= _narrow
            ? Row(
                children: [
                  Expanded(child: keyed(stacked: false)),
                  if (widget.balance case final balance?) ...[
                    const SizedBox(width: Tokens.space2),
                    balance,
                  ],
                ],
              )
            : present
            ? keyed(stacked: true)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  keyed(stacked: false),
                  if (widget.balance case final balance?) ...[
                    const SizedBox(height: Tokens.space2),
                    Align(alignment: Alignment.centerRight, child: balance),
                  ],
                ],
              ),
      ),
    );
  }

  /// Below this width the points pill sits under the greeting.
  static const _narrow = 480.0;
}

/// How long the kid home waits, loading or offline, before Wusel thinks (specs/25).
const kidThinkAfter = Duration(seconds: 2);

/// What Wusel says about [fact], at most eight words (specs/25 "Voice").
String _factLine(AppLocalizations l10n, KidFact fact) => switch (fact) {
  KidBirthdayFact() => l10n.wuselFactBirthdayYou,
  KidBadgeFact(:final title) => l10n.wuselBadge(title),
  KidTraditionFact(:final title) => l10n.wuselFactTradition(title),
  KidFirstLessonFact(:final subject) => l10n.wuselFactFirstLesson(subject),
  KidMealFact(slot: MealSlot.dinner, :final dish) => l10n.wuselFactMealDinner(
    dish,
  ),
  KidMealFact(:final dish) => l10n.wuselFactMealLunch(dish),
  KidCountdownFact<KidCountdownNews>(:final countdown) =>
    l10n.wuselFactCountdown(countdown.title, countdown.when),
  // Every countdown the greeting reads is a [KidCountdownNews].
  KidCountdownFact() => '',
};
