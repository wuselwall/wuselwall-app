import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/wusel/wusel.dart';
import 'package:wuselwall/features/birthdays/application/birthday_providers.dart';
import 'package:wuselwall/features/wusel/application/ambience.dart';
import 'package:wuselwall/features/wusel/ui/family_wusel.dart';

/// A special day on Today: Wusel in the party hat, even when it is quiet for this
/// grown-up (specs/25 "Where Wusel appears"). Core (ADR-024): birthdays show whatever
/// modules are switched off. A household that switched the birthday ambience off gets
/// none of it; the birthday itself is still on the calendar.
class BirthdayTodayCard extends ConsumerWidget {
  const BirthdayTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = [
      for (final m in ref.watch(birthdaysTodayMembersProvider)) m.displayName,
    ];
    if (names.isEmpty) return const SizedBox.shrink();
    final on = ref.watch(
      ambienceProvider.select((a) => a.birthdays.isNotEmpty),
    );
    if (!on) return const SizedBox.shrink();
    // The same 12 px below it as between the notices and the cards around it.
    return Card(
      margin: const EdgeInsets.only(bottom: Tokens.space3),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space4,
          vertical: Tokens.space3,
        ),
        child: WuselSays(
          line: context.l10n.wuselFactBirthday(names.join(' & ')),
          pose: WuselPose.cheer,
          outfit: WuselOutfit.party,
          size: 72,
          quietAllowed: true,
        ),
      ),
    );
  }
}
