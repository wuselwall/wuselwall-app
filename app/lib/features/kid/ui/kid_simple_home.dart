import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/core/ui/header_icon_button.dart';
import 'package:wuselwall/core/ui/swipe_stepper.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/board/ui/last_updated.dart';
import 'package:wuselwall/features/calendar/application/calendar_providers.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/acting_profile_bar.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/kid/application/child_view.dart';
import 'package:wuselwall/features/kid/application/kid_logic.dart';
import 'package:wuselwall/features/kid/application/kid_providers.dart';
import 'package:wuselwall/features/kid/application/kid_slots.dart';
import 'package:wuselwall/features/kid/ui/kid_home.dart';
import 'package:wuselwall/features/kid/ui/kid_today_page.dart';
import 'package:wuselwall/features/kid/ui/kid_widgets.dart';
import 'package:wuselwall/features/settings/application/settings_access.dart';
import 'package:wuselwall/features/settings/ui/open_settings.dart';

/// The simple view (specs/09 "The simple view"): what a child under twelve gets on every
/// device. One page without tabs, and nothing about anyone else: the child's chores,
/// school, appointments and the meal, for today and, where the family leaves the
/// calendar on for children, the next three days. No other day can be reached. What is
/// not the calendar's or the meal's comes from the modules that are on, through the
/// slots of [KidDay] in a fixed order (ADR-024).
///
/// A card opens a module's page ([kidSimplePageSlot]) inside the home, not as a route,
/// so the wall's idle timer and the avatar bar stay with it.
class KidSimpleHome extends ConsumerStatefulWidget {
  const KidSimpleHome({required this.member, this.onWall = false, super.key});

  final Member member;

  /// On the wall display: a way back to the week board stands in the band.
  final bool onWall;

  @override
  ConsumerState<KidSimpleHome> createState() => _KidSimpleHomeState();
}

class _KidSimpleHomeState extends ConsumerState<KidSimpleHome> {
  /// Anchors the coin's flight and keeps the pill's state (its count) across rebuilds.
  final _balanceKey = GlobalKey();
  final _cheers = ValueNotifier<int>(0);
  final _heldBalance = ValueNotifier<int?>(null);

  /// The page a card opened, or null for the child's days.
  KidTab? _open;

  /// The day in view, counted from today.
  int _day = 0;

  @override
  void dispose() {
    _cheers.dispose();
    _heldBalance.dispose();
    super.dispose();
  }

  void _show(KidTab? open) => setState(() => _open = open);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final member = widget.member;
    final today = ref.watch(kidTodayProvider);
    final days = ref.watch(childDaysProvider) ?? [today];
    // The day chosen yesterday is gone, and so is a page a guardian has switched off.
    final index = _day < days.length ? _day : 0;
    final pages = {
      for (final page in ref.slot(kidSimplePageSlot))
        if (page.offered?.call(ref) ?? true) page.tab: page,
    };
    final open = pages[_open];
    for (final listen in ref.slot(kidListenSlot)) {
      listen(ref, member.id);
    }

    final band = context.ww.band(
      open == null ? AppModule.today : open.tab.band,
    );
    final decor = open == null ? Decor.sun : open.tab.decor;
    final body = switch (open) {
      null => _Days(
        member: member,
        days: days,
        selected: index,
        onDay: (i) => setState(() => _day = i),
        balanceKey: _balanceKey,
        cheers: _cheers,
        heldBalance: _heldBalance,
        onOpen: _show,
      ),
      final page => page.build((
        member: member,
        days: days,
        day: index,
        onDay: (i) => setState(() => _day = i),
        onBack: () => _show(null),
      )),
    };

    return KidChrome(
      // The device's back button closes what a card opened, before it leaves the app.
      child: PopScope(
        canPop: open == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _show(null);
        },
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The band of what is open (specs/26), up under the status bar. It holds
              // the one way back and, for the grown-ups, the quiet gear.
              ColoredBox(
                color: band,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Tokens.space2,
                      vertical: Tokens.space1,
                    ),
                    child: Row(
                      children: [
                        if (open != null)
                          _BandButton(
                            key: const ValueKey('kid-simple-back'),
                            icon: Icons.arrow_back_rounded,
                            label: l10n.kidSimpleBack,
                            onTap: () => _show(null),
                          )
                        else if (widget.onWall)
                          _BandButton(
                            key: const ValueKey('kid-simple-week'),
                            icon: Icons.arrow_back_rounded,
                            label: l10n.boardBackToWeek,
                            onTap: () {
                              guardianStepDown(ref);
                              ref.read(actingProfileProvider.notifier).clear();
                            },
                          ),
                        const Spacer(),
                        if (ref.watch(settingsGearVisibleProvider))
                          HeaderIconButton(
                            tooltip: l10n.settingsTitle,
                            icon: Icons.settings,
                            onPressed: () =>
                                unawaited(openSettings(context, ref)),
                          )
                        else
                          const SizedBox.square(
                            dimension: kMinInteractiveDimension,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const StaleStrip(),
              Expanded(
                child: WithActingProfileBar(
                  // Who is here floats over the page (#311); a child's own phone has
                  // none.
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: KidDecorScope(
                      decor: decor,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: KidHome.maxContentWidth,
                          ),
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A way back in the band: an arrow and a word, as large as a kid's touch target.
class _BandButton extends StatelessWidget {
  const _BandButton({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 28),
    label: Text(label),
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      minimumSize: const Size(56, 56),
      textStyle: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

/// The child's days: Wusel's greeting, the day chips and the chosen day.
class _Days extends ConsumerWidget {
  const _Days({
    required this.member,
    required this.days,
    required this.selected,
    required this.onDay,
    required this.balanceKey,
    required this.cheers,
    required this.heldBalance,
    required this.onOpen,
  });

  final Member member;
  final List<DateTime> days;
  final int selected;
  final ValueChanged<int> onDay;
  final GlobalKey balanceKey;
  final ValueNotifier<int> cheers;
  final ValueNotifier<int?> heldBalance;
  final ValueChanged<KidTab> onOpen;

  /// Narrower than this, the four day buttons take two rows.
  static const _twoRowsBelow = 480.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.ww.member(member.color);
    final day = days[selected];
    final isToday = selected == 0;
    final kidDay = KidDay(
      member: member,
      day: day,
      isToday: isToday,
      simple: true,
      range: (days.first, kidTomorrowOf(days.last)),
      balanceKey: balanceKey,
      cheers: cheers,
      heldBalance: heldBalance,
      open: onOpen,
    );
    List<Widget> parts(ModuleSlot<KidDayPart> slot) =>
        kidParts(context, ref, slot, kidDay);

    final list = ListView(
      key: const ValueKey('kid-simple-days'),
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
          balance: ref.slot(kidBalanceSlot).firstOrNull?.call(kidDay),
          cheers: cheers,
        ),
        // A new badge, the family's moments (specs/27).
        ...parts(kidUnderGreetingSlot),
        if (days.length > 1) ...[
          const SizedBox(height: Tokens.space4),
          // One row on a tablet; on a phone two rows of two, so every word keeps
          // the same size ("Tomorrow" and "Wednesday" do not fit a quarter of 360 dp).
          LayoutBuilder(
            builder: (context, box) {
              final perRow = box.maxWidth < _twoRowsBelow ? 2 : days.length;
              Widget chip(int i) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(Tokens.space1),
                  child: _DayChip(
                    key: ValueKey('kid-simple-day-$i'),
                    date: days[i],
                    offset: i,
                    selected: i == selected,
                    onTap: () => onDay(i),
                  ),
                ),
              );
              return Column(
                children: [
                  for (var row = 0; row < days.length; row += perRow)
                    Row(
                      children: [
                        for (
                          var i = row;
                          i < row + perRow && i < days.length;
                          i++
                        )
                          chip(i),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
        // Today's chores.
        ...parts(kidSimpleLeadSlot),
        const SizedBox(height: Tokens.space4),
        // School and what to pack.
        ...parts(kidSimpleBeforeEventsSlot),
        KidEventsSection(
          actor: member.id,
          day: day,
          title: isToday ? null : l10n.kidSimpleAppointments,
        ),
        const SizedBox(height: Tokens.space4),
        KidMealCard(day: day),
        // The child's meal wish.
        ...parts(kidAfterMealSlot),
        if (!isToday) _NothingPlanned(day: kidDay),
        // The shopping list.
        ...parts(kidSimpleEndSlot),
      ],
    );
    // Children swipe before they read: left and right step through the days, as
    // the day buttons do (specs/09 "Gestures").
    if (days.length < 2) return list;
    return SwipeStepper(
      onPrevious: selected > 0 ? () => onDay(selected - 1) : null,
      onNext: selected < days.length - 1 ? () => onDay(selected + 1) : null,
      child: list,
    );
  }
}

/// One of the four days: "Heute", "Morgen", then the weekday. The weekday is what a
/// child knows; the date is only spoken.
class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.date,
    required this.offset,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final DateTime date;

  /// Days from today: 0 is today.
  final int offset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final word = switch (offset) {
      0 => l10n.kidTodayMarker,
      1 => l10n.kidSimpleTomorrow,
      _ => context.weekdayLong(date),
    };
    return Semantics(
      button: true,
      selected: selected,
      label: '$word, ${context.fullDate(date)}',
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? scheme.primary : context.ww.line,
            width: selected ? 3 : 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 72,
            // Four chips share a phone's width: a long weekday shrinks to fit rather
            // than run past the chip's border.
            child: Padding(
              padding: const EdgeInsets.all(Tokens.space2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  word,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: selected ? scheme.onPrimaryContainer : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A day ahead with nothing on it says so, instead of an empty page under the chips:
/// nothing a module has for the day (no school card, nothing to pack), no appointment
/// and no meal. Nothing while any of them still loads.
class _NothingPlanned extends ConsumerWidget {
  const _NothingPlanned({required this.day});

  final KidDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = [
      for (final check in ref.slot(kidDayBusySlot)) check(ref, day),
    ];
    final date = day.day;
    final window = ref.watch(occurrencesProvider((from: date, to: date)));
    if (busy.contains(null) || !window.hasValue) {
      return const SizedBox.shrink();
    }
    final nothing =
        !busy.contains(true) &&
        kidEventsFor(
          window.requireValue.occurrences,
          day.actor,
          date,
        ).isEmpty &&
        ref.watch(kidMealsProvider(date)).isEmpty;
    if (!nothing) return const SizedBox.shrink();
    return KidCard(
      key: const ValueKey('kid-simple-nothing'),
      child: Text(
        context.l10n.kidSimpleNothing,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
