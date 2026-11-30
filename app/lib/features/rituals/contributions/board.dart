import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/board/application/board_slots.dart';
import 'package:wuselwall/features/board/domain/week_board.dart';
import 'package:wuselwall/features/rituals/application/ritual_providers.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/table_question_widgets.dart';
import 'package:wuselwall/features/rituals/ui/week_review_widgets.dart';

/// What the rituals add to the wall (ADR-024, specs/27): the table question in the
/// header's middle during a meal, Sunday's look-back while it is open and the
/// Vorfreude countdowns in the footer.
final List<Contribution<Object?>> ritualsBoardContributions = [
  boardHeaderMiddleSlot.add(_tableQuestions),
  boardFooterSlot.add((
    place: BoardFooterPlace.start,
    build: _weekReview,
  ), order: 20),
  boardFooterSlot.add((
    place: BoardFooterPlace.middle,
    build: _countdowns,
  ), order: 30),
];

// Functions with declared types, not closures: a closure here would make the module's
// type depend on the providers it reads, which depend on the module list.

/// During the meal the table question takes the header's middle.
Widget? _tableQuestions(BuildContext context, WidgetRef ref) =>
    ref.watch(
          tableMomentProvider(Localizations.localeOf(context).languageCode),
        ) ==
        null
    ? null
    : const BoardTableQuestions();

/// Sunday's look-back, while it is open.
Widget? _weekReview(BuildContext context, WidgetRef ref, WeekBoard board) =>
    ref.watch(weekReviewDueProvider) == null
    ? null
    : const BoardWeekReviewTile();

/// Vorfreude: the nearest countdowns, as many as fit. Without any, nothing: the
/// footer counts it as absent.
Widget? _countdowns(BuildContext context, WidgetRef ref, WeekBoard board) =>
    ref.watch(countdownsProvider).isEmpty ? null : const BoardCountdowns();
