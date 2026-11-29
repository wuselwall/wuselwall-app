import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/connectivity/connectivity_provider.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/confetti.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/core/ui/whole_words_text.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/core/wusel/wusel_stage.dart';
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
import 'package:wuselwall/features/kid/ui/kid_birthday.dart';
import 'package:wuselwall/features/kid/ui/kid_new_badge.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/application/today_tradition_provider.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';
import 'package:wuselwall/features/rituals/ui/table_question_widgets.dart';
import 'package:wuselwall/features/rituals/ui/week_review_widgets.dart';
import 'package:wuselwall/features/school/application/school_providers.dart';
import 'package:wuselwall/features/school/domain/school_models.dart';
import 'package:wuselwall/features/tasks/application/tasks_providers.dart';
import 'package:wuselwall/features/tasks/data/tasks_repository.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';
import 'package:wuselwall/features/tasks/ui/task_widgets.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/application/celebration.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';
import 'package:wuselwall/features/wusel/ui/family_wusel.dart';
import 'package:wuselwall/features/wusel/ui/wusel_lines.dart';

/// "Mein Tag": the acting child's day. Chores as big cards that tick with a coin flying
/// to the balance; then today's lessons, tonight's meal and today's appointments.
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
    final l10n = context.l10n;
    final member = widget.member;
    final colors = context.ww.member(member.color);
    final balance = ref.watch(pointBalancesProvider).value;
    final points = kidBalanceOf(balance ?? const {}, member.id);
    // A grown-up's yes to a wished reward, from another device: the badge sound.
    kidListenForApprovals(ref, member.id);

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
          balance: ValueListenableBuilder<int?>(
            valueListenable: _heldBalance,
            builder: (context, held, _) => KidBalancePill(
              key: _balanceKey,
              balance: held ?? points,
              loaded: balance != null,
            ),
          ),
          cheers: _cheers,
          enter: _cameBack,
        ),
        // A new badge is Wusel's line in the greeting, which holds up the star; only
        // without a lively Wusel does it take a slim line of its own.
        if (ref.watch(lighterDayProvider).wusel != WuselPresence.lively)
          KidNewBadge(actor: member.id, withWusel: false),
        const WeekReviewCard(kid: true),
        const TableQuestionCard(kid: true),
        KidSectionTitle(l10n.kidTasksTitle),
        KidTasksSection(
          actor: member.id,
          balanceKey: _balanceKey,
          cheers: _cheers,
          heldBalance: _heldBalance,
          balance: points,
        ),
        KidCountdowns(actor: member.id),
        _SchoolSection(actor: member.id),
        const SizedBox(height: Tokens.space4),
        KidMealCard(day: ref.watch(kidTodayProvider)),
        KidWishCard(member: member),
        KidEventsSection(actor: member.id, day: ref.watch(kidTodayProvider)),
      ],
    );
  }
}

/// The chores of the day, the acting child's and the open ones. Ticking is optimistic:
/// the tick shows at once, the coin flies when the server has credited the points, and
/// "Rückgängig" stays on screen for five seconds.
class KidTasksSection extends ConsumerStatefulWidget {
  const KidTasksSection({
    required this.actor,
    required this.balanceKey,
    required this.cheers,
    required this.heldBalance,
    required this.balance,
    super.key,
  });

  final String actor;
  final GlobalKey balanceKey;
  final ValueNotifier<int> cheers;
  final ValueNotifier<int?> heldBalance;

  /// The balance shown now, held while Wusel carries the coin.
  final int balance;

  @override
  ConsumerState<KidTasksSection> createState() => _KidTasksSectionState();
}

class _KidTasksSectionState extends ConsumerState<KidTasksSection> {
  /// Ticked by the child but not yet confirmed by the list.
  final _pending = <String>{};

  /// Wusel's line for the finished list, picked once per visit so a rebuild does not
  /// change what it says.
  String? _allDoneLine;

  /// The all-done card: where Wusel goes for the last chore, since the card that was
  /// ticked moves down below it.
  final _allDoneKey = GlobalKey();

  /// The chores' order when Wusel set off for one, held until Wusel is home.
  List<String>? _frozenOrder;
  final _cardKeys = <String, GlobalKey>{};

  GlobalKey _keyFor(String id) => _cardKeys.putIfAbsent(id, GlobalKey.new);

  bool _done(TaskInstance t) => t.isTicked || _pending.contains(t.id);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tasks = ref.watch(tasksTodayProvider);
    return AsyncValueView<List<TaskInstance>>(
      value: tasks,
      onRetry: () => ref.invalidate(tasksTodayProvider),
      data: (all) {
        var items = kidMyTasks(all, widget.actor);
        // While Wusel visits a ticked card, the list keeps its order, so the card
        // does not slide away under Wusel; it moves to the end once Wusel is home.
        if (_frozenOrder case final order?) {
          int rank(TaskInstance t) {
            final i = order.indexOf(t.id);
            return i < 0 ? order.length : i;
          }

          items = [...items]..sort((a, b) => rank(a).compareTo(rank(b)));
        }
        if (items.isEmpty) {
          return KidCard(
            child: Text(
              l10n.kidTasksNone,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          );
        }
        final open = items.where((t) => !_done(t)).length;
        return Column(
          children: [
            if (open == 0)
              SizedBox(
                width: double.infinity,
                child: KidCard(
                  key: _allDoneKey,
                  color: context.ww.successContainer,
                  child: Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              l10n.kidTasksAllDone,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: Tokens.space2),
                          const EmojiPicture(emojiParty, size: 32),
                        ],
                      ),
                      const SizedBox(height: Tokens.space2),
                      // The last chore of the day: Wusel's line. Wusel itself cheers in
                      // the greeting, its home, after a jump over the list, so there
                      // is never a second Wusel (specs/25 "Wusel on the move").
                      Text(
                        _allDoneLine ??= WuselLines.pick(
                          l10n,
                          WuselMoment.allDone,
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            for (final t in items)
              Padding(
                padding: const EdgeInsets.only(bottom: Tokens.space2),
                child: _TaskCard(
                  key: _keyFor(t.id),
                  task: t,
                  done: _done(t),
                  onTap: () => unawaited(_tick(t)),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _tick(TaskInstance task) async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final reduce = kidReduceMotion(context);
    final actor = widget.actor;
    final celebration = container.read(celebrationProvider);
    // Whether this tick finishes the day's list (specs/26 "Celebrations").
    final mine = kidMyTasks(
      container.read(tasksTodayProvider).value ?? const [],
      actor,
    );
    final last = mine.where((t) => !_done(t) && t.id != task.id).isEmpty;
    // The tick sounds with the tick the child sees, at once: a sound 300 ms late feels
    // broken (specs/26). If the server then refuses, the card un-ticks with a message.
    // The last chore waits for the server instead and sounds only *fertig*, so the
    // child never hears two sounds on top of each other, nor a celebration for a tick
    // that did not count.
    if (!last) unawaited(celebration.cue(Cue.tick));
    setState(() => _pending.add(task.id));
    // A lively Wusel hops over to the card as the tick pops (specs/25 "Wusel on the
    // move"). For the last chore it goes to the all-done card, which appears above the
    // list and pushes the ticked card down; that card is there from the next frame.
    final stage = WuselStage.maybeOf(context);
    final balanceBefore = widget.heldBalance.value ?? widget.balance;
    final order = [for (final t in mine) t.id];
    final trip = _ChoreTrip(
      onTrip: (t) {
        if (!mounted) return;
        // The pill waits for the coin Wusel brings; released when Wusel is home
        // without one, or when the coin lands.
        widget.heldBalance.value = balanceBefore;
        setState(() => _frozenOrder = order);
        unawaited(
          t.done.then((_) {
            if (!t.carriedHome) _releaseBalance();
            if (mounted) setState(() => _frozenOrder = null);
          }),
        );
      },
    );
    if (stage == null) {
      trip.begin(null);
    } else if (last) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => trip.begin(mounted ? stage.visit(_allDoneKey) : null),
      );
    } else {
      trip.begin(stage.visit(_keyFor(task.id)));
    }
    final result = await container
        .read(tasksRepositoryProvider)
        .complete(actor: actor, instanceId: task.id);
    invalidateTasks(container.invalidate);
    if (!mounted) {
      trip.release((t) => t.goHome());
      return;
    }
    switch (result) {
      case Err(:final failure):
        // Home again, without a reaction: a refused tick is no moment for Wusel.
        trip.release((t) => t.goHome());
        setState(() => _pending.remove(task.id));
        context.showFailure(failure);
      case Ok(:final value):
        final points = value.pointsCredited;
        // One celebration per moment: ticking, undoing and ticking the last chore
        // again does not burst twice (specs/26).
        final celebrate =
            last && celebration.claimMoment(Celebration.lastChoreOf(actor));
        // Wusel takes the coin and carries it home, where it drops into the balance;
        // the coin sounds as it lands, unless *fertig* already sounded. Without a
        // trip the coin flies from the card, as before Wusel could travel.
        // The confetti and *fertig* go with Wusel's jump when Wusel travels, at once
        // otherwise.
        void burst([Offset? at]) {
          if (!mounted) return;
          showConfetti(
            context,
            origin: at,
            colors: [
              for (final c in container.read(wuselTuftsProvider))
                context.ww.member(c).ink,
              context.ww.points,
            ],
          );
          unawaited(celebration.cue(Cue.fertig));
        }

        trip.release(
          (t) => t.goHome(
            happy: true,
            celebrate: celebrate,
            onCelebrate: celebrate ? burst : null,
            carry: points > 0,
            onHome: points > 0
                ? (hand) {
                    if (!mounted) return;
                    kidFlyCoin(
                      context,
                      fromPoint: hand,
                      to: widget.balanceKey,
                      points: points,
                      onLanded: _releaseBalance,
                    );
                    if (!celebrate) unawaited(celebration.cue(Cue.coin));
                  }
                : null,
          ),
          without: () {
            if (celebrate) burst();
            if (!mounted || points <= 0) return;
            if (!reduce) {
              kidFlyCoin(
                context,
                from: _keyFor(task.id),
                to: widget.balanceKey,
                points: points,
              );
            }
            if (!celebrate) unawaited(celebration.cue(Cue.coin));
          },
        );
        if (celebrate) {
          setState(() => _allDoneLine = null);
          widget.cheers.value++;
        } else if (last && points <= 0) {
          // The day was celebrated already: this is an ordinary tick.
          unawaited(celebration.cue(Cue.tick));
        }
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              // It goes by itself (an action alone would keep it on screen), and
              // the kid home clears it when the child switches tab or person.
              persist: false,
              duration: const Duration(seconds: 5),
              content: Text(l10n.kidTaskDoneSnack(task.title)),
              action: SnackBarAction(
                label: l10n.kidUndo,
                onPressed: () => unawaited(
                  _undo(container, messenger, l10n, actor, task.id),
                ),
              ),
            ),
          );
    }
  }

  void _releaseBalance() {
    if (mounted) widget.heldBalance.value = null;
  }

  Future<void> _undo(
    ProviderContainer container,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
    String actor,
    String instanceId,
  ) async {
    final result = await container
        .read(tasksRepositoryProvider)
        .undo(actor: actor, instanceId: instanceId);
    invalidateTasks(container.invalidate);
    switch (result) {
      case Ok():
        if (mounted) setState(() => _pending.remove(instanceId));
      case Err(:final failure):
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failure.message(l10n))));
    }
  }
}

/// Wusel's trip for one tick. The trip may set off after the server has answered (the
/// last chore's trip waits a frame for the all-done card), so the answer is kept until
/// Wusel is on its way, or, when Wusel does not travel, handed to [without].
class _ChoreTrip {
  _ChoreTrip({required this.onTrip});

  /// Called once Wusel is on its way.
  final void Function(WuselTrip trip) onTrip;

  bool _begun = false;
  WuselTrip? _trip;
  void Function(WuselTrip trip)? _go;
  VoidCallback? _without;

  void begin(WuselTrip? trip) {
    _begun = true;
    _trip = trip;
    if (trip != null) onTrip(trip);
    final go = _go;
    final without = _without;
    _go = null;
    _without = null;
    if (go == null) return;
    trip == null || trip.isOver ? without?.call() : go(trip);
  }

  void release(void Function(WuselTrip trip) go, {VoidCallback? without}) {
    if (!_begun) {
      _go = go;
      _without = without;
    } else if (_trip case final trip? when !trip.isOver) {
      go(trip);
    } else {
      // No trip, or Wusel already went home by itself (a slow answer): the moment
      // as it was before Wusel could travel.
      without?.call();
    }
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.done,
    required this.onTap,
    super.key,
  });

  final TaskInstance task;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ww = context.ww;
    // A chore open to anyone says so: the family page counts only a child's own,
    // and the two should not seem to disagree. "Fertig" is only spoken: the green
    // card and its tick already show it.
    final status = task.awaitsApproval
        ? l10n.kidAwaitsCheck
        : done
        ? null
        : task.assignedProfileId == null
        ? l10n.tasksOpenForAnyone
        : null;
    // Done, the card fills with the brand tint and keeps full contrast: no fading
    // and no strike-through (specs/26 "The kid register's sticker skin").
    return Semantics(
      button: true,
      enabled: !done,
      label: [
        task.title,
        if (done && !task.awaitsApproval) l10n.kidDone,
        ?status,
        if (!done && task.points > 0) l10n.tasksPointsCount(task.points),
      ].join(', '),
      child: KidCard(
        onTap: done ? null : onTap,
        // Waiting for a grown-up's check is not done yet: a quiet card with an
        // hourglass rather than the green tick (specs/06 "Verification").
        color: !done
            ? null
            : task.awaitsApproval
            ? theme.colorScheme.surfaceContainerHigh
            : ww.successContainer,
        child: ExcludeSemantics(
          // One spoken label for the card (title, status, points): the children would
          // otherwise repeat the title (A10).
          child: Row(
            children: [
              ExcludeSemantics(
                child: EmojiPicture(
                  taskIconAsset(task.iconKey) ?? taskIconAsset('star')!,
                  size: 40,
                ),
              ),
              const SizedBox(width: Tokens.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      // The card's label already says the title; it is not read twice.
                      child: WholeWordsText(
                        task.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: Tokens.space3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (!done && task.points > 0)
                          PointsCoin(points: task.points, fontSize: 19),
                        if (status != null)
                          Text(status, style: theme.textTheme.bodyLarge)
                        // A bare number is a riddle: the coin says what it is.
                        else if (!done && task.points > 0)
                          Text(
                            l10n.tasksPointsUnit(task.points),
                            style: theme.textTheme.bodyLarge,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              _TickPop(
                done: done,
                child: Icon(
                  !done
                      ? Icons.radio_button_unchecked_rounded
                      : task.awaitsApproval
                      ? Icons.hourglass_top_rounded
                      : Icons.check_circle_rounded,
                  size: 44,
                  color: done && !task.awaitsApproval
                      ? ww.success
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tick on a chore card: it pops in on the snappy spring when the chore is done,
/// overshooting a little, and settles back small when it is undone. Under reduced
/// motion it lands at once (specs/26 "Motion").
class _TickPop extends StatefulWidget {
  const _TickPop({required this.done, required this.child});

  final bool done;
  final Widget child;

  /// The open circle sits a little smaller than the tick.
  static const open = 0.85;

  /// Where the pop starts from.
  static const from = 0.5;

  @override
  State<_TickPop> createState() => _TickPopState();
}

class _TickPopState extends State<_TickPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController.unbounded(
    vsync: this,
    value: widget.done ? 1 : _TickPop.open,
  );

  @override
  void didUpdateWidget(_TickPop old) {
    super.didUpdateWidget(old);
    if (old.done == widget.done) return;
    final target = widget.done ? 1.0 : _TickPop.open;
    if (!motionAllowed(context)) {
      _scale.value = target;
      return;
    }
    unawaited(
      _scale.animateWith(
        SpringSimulation(
          Tokens.springSnappy,
          widget.done ? _TickPop.from : _scale.value,
          target,
          0,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

/// Today's school as one card, from `school-week` (today and tomorrow in one call):
/// the hours, the lesson running now and the changes. A tap opens the timetable tab,
/// where the lessons are; *Mein Tag* does not list them twice. What to pack for
/// tomorrow (the lessons' equipment and the things noted for the day, specs/15) is a
/// footer. A child without a timetable sees only that footer, when there is one.
class _SchoolSection extends ConsumerWidget {
  const _SchoolSection({required this.actor});

  final String actor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(kidTodayProvider);
    final tomorrow = kidTomorrowOf(today);
    final minutes = ref.watch(kidMinutesProvider);
    final week = ref.watch(schoolWeekProvider((today, tomorrow)));

    return AsyncValueView<SchoolWeek>(
      value: week,
      onRetry: () => ref.invalidate(schoolWeekProvider((today, tomorrow))),
      data: (w) {
        final needs = w.toBringOf(actor, tomorrow);
        if (w.timetableOf(actor) == null) {
          return needs.isEmpty ? const SizedBox.shrink() : KidPackCard(needs);
        }
        final day = w.dayOf(actor, today);
        final summary = kidSchoolSummary(day, minutes);
        final lines = summary == null
            ? [
                day?.holidayName != null
                    ? l10n.kidHoliday(day!.holidayName!)
                    : l10n.kidNoSchoolToday,
              ]
            : [
                '${context.time(summary.starts)}\u00A0–\u00A0'
                    '${context.time(summary.ends)}',
                if (summary.now case final subject?)
                  l10n.kidSchoolNowSubject(subject),
                if (summary.changes > 0) l10n.kidSchoolChanges(summary.changes),
              ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KidSectionTitle(l10n.kidSchoolTitle),
            Semantics(
              button: true,
              label: lines.join(', '),
              excludeSemantics: true,
              child: KidCard(
                onTap: () =>
                    ref.read(kidTabProvider.notifier).select(KidTab.school),
                child: Row(
                  children: [
                    const Icon(Icons.school_rounded, size: 40),
                    const SizedBox(width: Tokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lines.first,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontFamily: summary == null
                                  ? null
                                  : Tokens.fontNumeric,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          for (final line in lines.skip(1))
                            Text(line, style: theme.textTheme.bodyLarge),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 32),
                  ],
                ),
              ),
            ),
            if (needs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Tokens.space3),
                child: KidPackCard(needs),
              ),
          ],
        );
      },
    );
  }
}

/// What to pack, on the lemon paper: "Morgen brauchst du: …" on today's page, and
/// "Du brauchst: …" where the page is about the day itself (the simple view's days
/// ahead).
class KidPackCard extends StatelessWidget {
  const KidPackCard(this.needs, {this.forTomorrow = true, super.key});

  final List<String> needs;

  /// Whether [needs] are tomorrow's, seen from today.
  final bool forTomorrow;

  @override
  Widget build(BuildContext context) => KidCard(
    color: context.ww.paper(
      PaperTints.tints.firstWhere((t) => t.key == 'lemon'),
    ),
    child: Row(
      children: [
        const Icon(Icons.backpack_rounded, size: 32),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: Text(
            forTomorrow
                ? context.l10n.kidTomorrowNeeds(needs.join(', '))
                : context.l10n.kidSimpleNeeds(needs.join(', ')),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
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
  final Widget balance;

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

    // Offline (no network, or the board's last refresh failed, as on the wall) or the
    // day's chores still loading: after 2 s Wusel thinks instead of waving.
    final offline =
        ref.watch(connectivityProvider).value == false ||
        ref.watch(boardProvider.select((s) => s.isStale));
    final loading = ref.watch(
      tasksTodayProvider.select((t) => t.isLoading && !t.hasValue),
    );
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
      final badge = ref.watch(kidNewBadgeProvider(member.id));
      // After the hello, the day's first useful fact (specs/25).
      final fact = night || thinking
          ? null
          : kidFirstFact(
              ownBirthday: birthday,
              newBadge: badge?.title,
              minutesNow: ref.watch(kidMinutesProvider),
              tradition: ref.watch(todayTraditionProvider),
              school: ref
                  .watch(schoolWeekProvider((today, kidTomorrowOf(today))))
                  .value
                  ?.dayOf(member.id, today),
              meal: ref.watch(
                boardProvider.select(
                  (s) => s.board?.days
                      .where((d) => d.date == today)
                      .firstOrNull
                      ?.meal,
                ),
              ),
              countdown: ref
                  .watch(countdownsProvider)
                  .where((c) => c.isFor(member.id))
                  .firstOrNull,
            );
      final line = thinking
          ? (offline ? l10n.wuselOffline : l10n.wuselWaiting)
          : fact == null
          ? hello
          : '$hello ${_factLine(l10n, fact, today, member.id)}';
      if (fact is KidBadgeFact && badge != null) {
        KidNewBadge.cueOnce(context, ref, member.id, badge);
      }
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
                  const SizedBox(width: Tokens.space2),
                  widget.balance,
                ],
              )
            : present
            ? keyed(stacked: true)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  keyed(stacked: false),
                  const SizedBox(height: Tokens.space2),
                  Align(
                    alignment: Alignment.centerRight,
                    child: widget.balance,
                  ),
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
String _factLine(
  AppLocalizations l10n,
  KidFact fact,
  DateTime today,
  String viewer,
) => switch (fact) {
  KidBirthdayFact() => l10n.wuselFactBirthdayYou,
  KidBadgeFact(:final title) => l10n.wuselBadge(title),
  KidTraditionFact(:final title) => l10n.wuselFactTradition(title),
  KidFirstLessonFact(:final subject) => l10n.wuselFactFirstLesson(subject),
  KidMealFact(slot: MealSlot.dinner, :final dish) => l10n.wuselFactMealDinner(
    dish,
  ),
  KidMealFact(:final dish) => l10n.wuselFactMealLunch(dish),
  KidCountdownFact(:final countdown) => l10n.wuselFactCountdown(
    countdownTitle(l10n, countdown, viewer: viewer, today: today),
    countdownWhen(l10n, countdown, today),
  ),
};
