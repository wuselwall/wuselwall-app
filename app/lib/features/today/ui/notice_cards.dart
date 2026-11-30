import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/today/application/today_providers.dart';
import 'package:wuselwall/features/today/application/today_slots.dart';
import 'package:wuselwall/features/today/data/notices_repository.dart';
import 'package:wuselwall/features/today/domain/notice.dart';

/// The notices at the top of the adult Today tab (specs/20 J2, J4): "Julia ist
/// beigetreten" for guardians, "Neu angemeldet: ‹Gerät›" on the account's other
/// phones, and a guardian's reset of someone's second factor or password (to that person
/// and the other guardians), and "Sabine kauft gerade ein" while another adult's
/// shopping trip runs (specs/07 "Telling the others"). Each is dismissed with "Gesehen"
/// and links to where the household can act: Einstellungen lists the members and, with
/// the revoke action, the devices; a module's kind (a trip) comes with its look and link
/// through [todayNoticeSlot].
class NoticeCards extends ConsumerWidget {
  const NoticeCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticesProvider).value ?? const <AppNotice>[];
    if (notices.isEmpty) return const SizedBox.shrink();
    final modules = {
      for (final entry in ref.slot(todayNoticeSlot)) entry.kind: entry.look,
    };
    return Column(
      children: [
        for (final notice in notices)
          if (_coreLooks[notice.kind] ?? modules[notice.kind] case final look?)
            _NoticeCard(notice: notice, look: look),
      ],
    );
  }
}

/// The kinds the core itself tells; every other kind belongs to a module.
const _coreLooks = <NoticeKind, TodayNoticeLookOf>{
  NoticeKind.join: _joinLook,
  NoticeKind.signIn: _signInLook,
  NoticeKind.mfaReset: _mfaResetLook,
  NoticeKind.passwordResetIssued: _passwordResetLook,
};

VoidCallback _toSettings(BuildContext context) =>
    () => unawaited(context.push<void>(Routes.settings));

TodayNoticeLook _joinLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) => (
  icon: Icons.person_add_alt_1,
  text: context.l10n.todayNoticeJoined(notice.name),
  linkLabel: context.l10n.todayNoticeMembers,
  onLink: _toSettings(context),
);

TodayNoticeLook _signInLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) => (
  icon: Icons.phone_iphone,
  text: context.l10n.todayNoticeSignIn(notice.name),
  linkLabel: context.l10n.todayNoticeDevices,
  onLink: _toSettings(context),
);

TodayNoticeLook _mfaResetLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) {
  final l10n = context.l10n;
  return (
    icon: Icons.lock_reset,
    text: _forMe(ref, notice)
        ? l10n.accountNoticeMfaResetYou(notice.name)
        : l10n.accountNoticeMfaReset(notice.name, _target(ref, notice)),
    linkLabel: l10n.todayNoticeMembers,
    onLink: _toSettings(context),
  );
}

TodayNoticeLook _passwordResetLook(
  BuildContext context,
  WidgetRef ref,
  AppNotice notice,
) {
  final l10n = context.l10n;
  return (
    icon: Icons.password,
    text: _forMe(ref, notice)
        ? l10n.accountNoticePasswordResetYou(notice.name)
        : l10n.accountNoticePasswordReset(notice.name, _target(ref, notice)),
    linkLabel: l10n.todayNoticeMembers,
    onLink: _toSettings(context),
  );
}

/// A reset names the person it was done for: "you" when that is the viewer.
bool _forMe(WidgetRef ref, AppNotice notice) =>
    notice.profileId != null &&
    notice.profileId == ref.watch(actingProfileProvider);

String _target(WidgetRef ref, AppNotice notice) =>
    (ref.watch(membersProvider).value ?? const [])
        .where((m) => m.id == notice.profileId)
        .map((m) => m.displayName)
        .firstOrNull ??
    '';

class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({required this.notice, required this.look});

  final AppNotice notice;
  final TodayNoticeLookOf look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (:icon, :text, :linkLabel, :onLink) = look(context, ref, notice);
    return Card(
      margin: const EdgeInsets.only(bottom: Tokens.space3),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space4,
          vertical: Tokens.space3,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final effectiveWidth =
                constraints.maxWidth /
                MediaQuery.textScalerOf(context).scale(1);
            final stackActions = effectiveWidth < 500;
            final message = Text(
              text,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            );
            final settingsButton = TextButton(
              onPressed: onLink,
              child: Text(linkLabel),
            );
            final dismissButton = TextButton(
              onPressed: () => unawaited(_dismiss(context, ref)),
              child: Text(l10n.todayNoticeDismiss),
            );

            if (stackActions) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: theme.colorScheme.primary),
                      const SizedBox(width: Tokens.space3),
                      Expanded(child: message),
                    ],
                  ),
                  const SizedBox(height: Tokens.space1),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Tokens.space1,
                    children: [settingsButton, dismissButton],
                  ),
                ],
              );
            }

            return Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: Tokens.space3),
                Expanded(child: message),
                settingsButton,
                dismissButton,
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _dismiss(BuildContext context, WidgetRef ref) async {
    final container = ProviderScope.containerOf(context);
    final actor = container.read(actingProfileProvider);
    if (actor == null) return;
    final result = await ref
        .read(noticesRepositoryProvider)
        .dismiss(actor: actor, key: notice.key);
    container.invalidate(noticesProvider);
    if (!context.mounted) return;
    if (result case Err(:final failure)) context.showFailure(failure);
  }
}
