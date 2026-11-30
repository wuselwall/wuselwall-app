import 'package:flutter/material.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/emoji_picture.dart';
import 'package:wuselwall/features/calendar/domain/event_icons.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/pocket_money/ui/money_text.dart';

/// An amount in large type, read out in words ("12 Franken 50").
class MoneyAmount extends StatelessWidget {
  const MoneyAmount({
    required this.minor,
    required this.currency,
    this.style,
    this.signed = false,
    super.key,
  });

  final int minor;
  final String currency;
  final TextStyle? style;

  /// "+CHF 5" for money that came in.
  final bool signed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.spokenMoney(minor, currency),
    excludeSemantics: true,
    child: Text(
      signed
          ? context.signedMoney(minor, currency)
          : context.money(minor, currency),
      style: style,
    ),
  );
}

/// The goal's picture, or a piggy bank for a goal without one.
class GoalPicture extends StatelessWidget {
  const GoalPicture({required this.iconKey, required this.size, super.key});

  final String? iconKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = eventIconAsset(iconKey);
    if (asset != null) return EmojiPicture(asset, size: size);
    return Icon(
      Icons.savings_rounded,
      size: size,
      color: Theme.of(context).colorScheme.primary,
    );
  }
}

/// A goal's bar: the balance against the price, nothing reserved. With [currency] it
/// says what is missing ("Noch CHF 9.50 bis zum Ziel"); without (the wall) it shows no
/// amount at all, only the bar and the title.
class GoalBar extends StatelessWidget {
  const GoalBar({
    required this.goal,
    this.currency,
    this.large = false,
    super.key,
  });

  final SavingsGoal goal;
  final String? currency;

  /// The simple view: a larger picture and line.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ww = context.ww;
    final percent = (goal.progressPermille / 10).floor();
    final currency = this.currency;
    final remaining = goal.remainingMinor;
    final line = goal.covered
        ? l10n.pocketMoneyGoalEnough
        : currency != null && remaining != null
        ? l10n.pocketMoneyGoalLeft(context.money(remaining, currency))
        : null;
    final spokenLine = goal.covered
        ? l10n.pocketMoneyGoalEnough
        : currency != null && remaining != null
        ? l10n.pocketMoneyGoalLeft(context.spokenMoney(remaining, currency))
        : l10n.pocketMoneyGoalPercent(percent);
    return Semantics(
      label: '${goal.title}. $spokenLine',
      value: l10n.pocketMoneyGoalPercent(percent),
      excludeSemantics: true,
      child: Row(
        children: [
          GoalPicture(iconKey: goal.iconKey, size: large ? 64 : 40),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.title,
                  style:
                      (large
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.titleMedium)
                          ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: Tokens.space1),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: goal.progress,
                    minHeight: large ? 16 : 10,
                    color: goal.covered
                        ? ww.success
                        : theme.colorScheme.primary,
                    backgroundColor: ww.sunken,
                  ),
                ),
                if (line != null) ...[
                  const SizedBox(height: Tokens.space1),
                  Text(
                    line,
                    style:
                        (large
                                ? theme.textTheme.titleMedium
                                : theme.textTheme.bodyMedium)
                            ?.copyWith(
                              fontWeight: goal.covered ? FontWeight.w700 : null,
                            ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One booking of the history: its plain words, its day and the signed amount.
class BookingRow extends StatelessWidget {
  const BookingRow({required this.booking, required this.currency, super.key});

  final MoneyBooking booking;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ww = context.ww;
    final words = bookingWords(context.l10n, booking);
    final incoming = booking.amountMinor > 0;
    final day = context.moneyDay(booking.bookedOn);
    return MergeSemantics(
      child: ListTile(
        key: ValueKey('money-booking-${booking.id}'),
        contentPadding: EdgeInsets.zero,
        leading: Icon(switch (booking.reason) {
          MoneyReason.allowance => Icons.event_repeat_rounded,
          MoneyReason.gift => Icons.card_giftcard_rounded,
          MoneyReason.payout => Icons.payments_outlined,
          MoneyReason.purchase => Icons.shopping_bag_outlined,
          MoneyReason.adjustment => Icons.tune_rounded,
          MoneyReason.opening => Icons.savings_outlined,
        }),
        title: Text(words),
        subtitle: Text(day),
        trailing: MoneyAmount(
          minor: booking.amountMinor,
          currency: currency,
          signed: true,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: incoming ? ww.success : null,
          ),
        ),
      ),
    );
  }
}
