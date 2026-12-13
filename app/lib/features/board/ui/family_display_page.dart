import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/header_icon_button.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/application/family_display_mode.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/board/ui/board_format.dart';
import 'package:wuselwall/features/board/ui/board_header.dart';
import 'package:wuselwall/features/board/ui/details/day_detail.dart';
import 'package:wuselwall/features/board/ui/kiosk_display.dart';
import 'package:wuselwall/features/board/ui/week_board_page.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/ui/acting_profile_bar.dart';
import 'package:wuselwall/features/settings/ui/open_settings.dart';
import 'package:wuselwall/features/wusel/ui/ambience_sky.dart';

/// The shared glanceable home, with the same profile picker on the tablet
/// and on the kitchen wall.
class FamilyDisplayPage extends ConsumerWidget {
  const FamilyDisplayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(deviceProvider).value;
    final initial = ref.watch(deviceRegisterProvider) == UiRegister.kiosk
        ? FamilyDisplayMode.calendar
        : FamilyDisplayMode.today;
    final modeProvider = familyDisplayModeProvider((
      deviceId: device?.deviceId ?? '',
      initial: initial,
    ));
    final mode = ref.watch(modeProvider).value ?? initial;
    final l10n = context.l10n;
    return KioskDisplay(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  Tokens.space4,
                  Tokens.space2,
                  Tokens.space2,
                  Tokens.space2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SegmentedButton<FamilyDisplayMode>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: FamilyDisplayMode.today,
                              label: Text(l10n.boardToday),
                            ),
                            ButtonSegment(
                              value: FamilyDisplayMode.calendar,
                              label: Text(l10n.calendarTitle),
                            ),
                          ],
                          selected: {mode},
                          onSelectionChanged: (selected) => unawaited(
                            ref
                                .read(modeProvider.notifier)
                                .select(selected.single),
                          ),
                        ),
                      ),
                    ),
                    HeaderIconButton(
                      wall: true,
                      tooltip: l10n.settingsTitle,
                      icon: Icons.settings,
                      onPressed: () => unawaited(openSettings(context, ref)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: WithActingProfileBar(
                  overlayVisible: ModalRoute.isCurrentOf(context) ?? true,
                  child: SafeArea(
                    top: false,
                    child: switch (mode) {
                      FamilyDisplayMode.today => const _TodaySummary(),
                      FamilyDisplayMode.calendar => const WeekBoardPage(
                        showSettings: false,
                      ),
                    },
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

class _TodaySummary extends ConsumerWidget {
  const _TodaySummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(boardProvider);
    final board = snapshot.board;
    if (board == null) {
      final failure = snapshot.failure;
      return failure == null
          ? const Center(child: DelayedSpinner())
          : ErrorView(
              error: failure,
              onRetry: () =>
                  unawaited(ref.read(boardProvider.notifier).refresh()),
            );
    }

    // The calendar may already show next week after the Sunday rollover.
    // Today still belongs to the week ending on that Sunday.
    final today = board.today;
    final index = board.days.indexWhere((day) => day.date == today);
    if (index < 0) {
      final monday = DateTime(
        today.year,
        today.month,
        today.day - today.weekday + 1,
      );
      final current = boardWeekProvider(monday);
      return AsyncValueView(
        value: ref.watch(current),
        onRetry: () => ref.invalidate(current),
        data: (week) => _summary(context, ref, snapshot, week, today),
      );
    }
    return _summary(context, ref, snapshot, board, today);
  }

  Widget _summary(
    BuildContext context,
    WidgetRef ref,
    BoardSnapshot snapshot,
    WeekBoard board,
    DateTime today,
  ) {
    final now = ref.watch(nowProvider);
    final theme = Theme.of(context);
    final index = board.days.indexWhere((day) => day.date == today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmbienceSky(
          fallback: theme.colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Tokens.space6,
              vertical: Tokens.space4,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Tokens.space4,
              runSpacing: Tokens.space2,
              children: [
                Text(
                  context.fullDate(today),
                  style: theme.textTheme.headlineMedium,
                ),
                Text(
                  context.time(TimeOfDay.fromDateTime(now)),
                  style: theme.textTheme.headlineLarge,
                ),
              ],
            ),
          ),
        ),
        if (snapshot.isStale) const BoardOfflineBanner(),
        if (index >= 0)
          Expanded(
            child: DayDetailBody(
              board: board,
              dayIndex: index,
              host: context,
              summary: true,
            ),
          ),
      ],
    );
  }
}
