import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/features/rituals/ui/countdown_widgets.dart';
import 'package:wuselwall/features/rituals/ui/meal_wish_widgets.dart';
import 'package:wuselwall/features/rituals/ui/table_question_widgets.dart';
import 'package:wuselwall/features/rituals/ui/week_review_widgets.dart';

/// The rituals on Today (specs/27): the Sunday look-back, the table question during the
/// meal, the nearest countdown and new meal wishes, after the birthday card (core). Each
/// shows only when it has something to say; none of them is a notification.
class RitualCards extends StatelessWidget {
  const RitualCards({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The same 12 px between these cards as between the notices, approvals and
    // getting started above them: one rhythm down Today.
    return Theme(
      data: theme.copyWith(
        cardTheme: theme.cardTheme.copyWith(
          margin: const EdgeInsets.only(bottom: Tokens.space3),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WeekReviewCard(),
          TableQuestionCard(),
          TodayCountdown(),
          TodayWishCard(),
        ],
      ),
    );
  }
}
