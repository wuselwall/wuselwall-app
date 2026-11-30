import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/pocket_money/application/pocket_money_providers.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';

/// After a write: the accounts, the child's history and the notices are read again (the
/// realtime broadcast does the same on the other devices).
void invalidateMoney(WidgetRef ref, String? profileId) {
  ref
    ..invalidate(moneyAccountsProvider)
    ..invalidate(noticesProvider);
  if (profileId != null) ref.invalidate(moneyHistoryProvider(profileId));
}

/// Runs [write] as the acting person, then reads the accounts again and says [done] or
/// the failure. True when it went through.
Future<bool> runMoneyWrite<T>(
  BuildContext context,
  WidgetRef ref, {
  required String? profileId,
  required Future<Result<T>> Function(String? actor) write,
  String Function(AppLocalizations l10n, T value)? done,
}) async {
  final actor = ref.read(actingProfileProvider);
  final result = await write(actor);
  invalidateMoney(ref, profileId);
  if (!context.mounted) return result is Ok;
  switch (result) {
    case Ok(:final value):
      if (done != null) context.showMessage(done(context.l10n, value));
      return true;
    case Err(:final failure):
      context.showFailure(failure);
      return false;
  }
}
