import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/confetti.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/core/ui/whole_words_text.dart';
import 'package:wuselwall/core/wusel/wusel_stage.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/tasks/application/kid_tasks.dart';
import 'package:wuselwall/features/tasks/application/tasks_providers.dart';
import 'package:wuselwall/features/tasks/data/tasks_repository.dart';
import 'package:wuselwall/features/tasks/domain/tasks_models.dart';
import 'package:wuselwall/features/tasks/ui/task_widgets.dart';
import 'package:wuselwall/features/wusel/application/celebration.dart';
import 'package:wuselwall/features/wusel/application/wusel_settings.dart';
import 'package:wuselwall/features/wusel/ui/wusel_lines.dart';

/// The child's points beside the greeting (specs/09 "What a child sees"): the balance
/// the coins fly to. In the simple view, which has no tab for them, a tap opens the
/// points.
class KidPointsBalance extends ConsumerWidget {
  const KidPointsBalance({required this.day, super.key});

  final KidDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(pointBalancesProvider).value;
    final points = kidBalanceOf(balance ?? const {}, day.actor);
    final pill = ValueListenableBuilder<int?>(
      valueListenable: day.heldBalance,
      builder: (context, held, _) => KidBalancePill(
        key: day.balanceKey,
        balance: held ?? points,
        loaded: balance != null,
      ),
    );
    if (!day.simple) return pill;
    // The stars lead to what they buy: the simple view has no tab for them.
    return Semantics(
      button: true,
      label: context.l10n.kidYourPoints,
      child: InkWell(
        key: const ValueKey('kid-simple-points'),
        customBorder: const StadiumBorder(),
        onTap: () => day.open(KidTab.points),
        child: pill,
      ),
    );
  }
}

/// "Meine Ämtli" and the chores, as a child's page shows them.
List<Widget> kidChores(BuildContext context, WidgetRef ref, KidDay day) {
  final balance = ref.watch(pointBalancesProvider).value;
  return [
    KidSectionTitle(context.l10n.kidTasksTitle),
    KidTasksSection(
      actor: day.actor,
      balanceKey: day.balanceKey,
      cheers: day.cheers,
      heldBalance: day.heldBalance,
      balance: kidBalanceOf(balance ?? const {}, day.actor),
    ),
  ];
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
