import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/pocket_money/data/pocket_money_repository.dart';
import 'package:wuselwall/features/pocket_money/domain/pocket_money_models.dart';
import 'package:wuselwall/features/settings/application/household_settings_providers.dart';

/// The realtime topic every write of pocket money broadcasts (specs/31 "Writes").
const pocketMoneyTopic = 'pocket_money';

/// Re-runs the calling provider when the household's pocket money changes.
void refreshOnPocketMoney(Ref ref) {
  ref.watch(deviceKeyProvider);
  final householdId = ref.watch(deviceProvider).value?.householdId;
  if (householdId != null) {
    refreshOnInvalidation(
      ref,
      householdId: householdId,
      topic: pocketMoneyTopic,
    );
  }
}

/// The accounts the person at the device may see (specs/31): every child's for an adult,
/// its own for a child, at most the goals on the wall. Empty while pocket money is off,
/// without asking the server. A failure is an error value, for the page to show with a
/// retry; a stored answer stands in without network (marked stale on the homes).
final moneyAccountsProvider = FutureProvider.autoDispose<List<MoneyAccount>>((
  ref,
) async {
  if (!ref.watch(pocketMoneyOnProvider)) return const [];
  refreshOnPocketMoney(ref);
  final actor = ref.watch(actingProfileProvider);
  return (await ref.watch(pocketMoneyRepositoryProvider).accounts(actor: actor))
      .unwrap();
});

/// One child's account, when the person at the device may see it; null otherwise (a
/// sibling's on a child's device is never in the list).
final moneyAccountProvider = Provider.autoDispose.family<MoneyAccount?, String>(
  (ref, profileId) {
    final accounts = ref.watch(moneyAccountsProvider).value ?? const [];
    return accounts.where((a) => a.profileId == profileId).firstOrNull;
  },
);

/// The first page of one child's history, newest first. Asked only for a child whose
/// account the person sees, so a child's device never asks for a sibling's.
final moneyHistoryProvider = FutureProvider.autoDispose
    .family<MoneyHistoryPage, String>((ref, profileId) async {
      if (!ref.watch(pocketMoneyOnProvider)) return MoneyHistoryPage.empty;
      refreshOnPocketMoney(ref);
      final actor = ref.watch(actingProfileProvider);
      return (await ref
              .watch(pocketMoneyRepositoryProvider)
              .history(actor: actor, profileId: profileId))
          .unwrap();
    });

/// Whether a payout or a purchase may take a balance below zero
/// (`pocket_money.allow_advance`, off).
final moneyAllowAdvanceProvider = Provider<bool>((ref) {
  final entries = ref.watch(householdSettingsProvider).value ?? const [];
  return resolveSetting(entries, 'pocket_money.allow_advance')?.value == true;
});

/// The household's currency (`pocket_money.currency`) where no account says it: the
/// sheets of a family without an account yet.
final moneyCurrencyProvider = Provider<String>((ref) {
  final accounts = ref.watch(moneyAccountsProvider).value ?? const [];
  final fromAccount = accounts.map((a) => a.currency).nonNulls.firstOrNull;
  if (fromAccount != null) return fromAccount;
  final entries = ref.watch(householdSettingsProvider).value ?? const [];
  final value = resolveSetting(entries, 'pocket_money.currency')?.value;
  return value is String ? value : 'EUR';
});

/// Who is at the device, as pocket money cares: a guardian books and decides, another
/// adult reads, a child sees its own account.
enum MoneyRole { guardian, adult, child, nobody }

final moneyRoleProvider = Provider<MoneyRole>((ref) {
  final Member? member = ref.watch(actingMemberProvider);
  if (member == null) return MoneyRole.nobody;
  if (member.isChild) return MoneyRole.child;
  return member.isGuardian ? MoneyRole.guardian : MoneyRole.adult;
});

/// The active children of the household, in the members' order.
final moneyChildrenProvider = Provider.autoDispose<List<Member>>((ref) {
  final members = ref.watch(membersProvider).value ?? const <Member>[];
  return [
    for (final m in members)
      if (m.isChild && m.active) m,
  ];
});
