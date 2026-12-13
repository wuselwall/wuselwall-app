import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/identity/ui/member_circle.dart';
import 'package:wuselwall/features/identity/ui/pin_pad.dart';
import 'package:wuselwall/features/settings/application/settings_access.dart';

/// A tap-to-switch device verifies an adult before opening any settings.
Future<void> openSettings(BuildContext context, WidgetRef ref) async {
  final device = ref.read(deviceProvider).value;
  if (device == null) return;
  if (!device.deviceClass.isTapToSwitch) {
    await context.push<void>(Routes.settings);
    return;
  }
  final actor = ref.read(actingProfileProvider);
  String? picked = actor;
  if (picked == null && settingsCanChooseMember(device)) {
    picked = await showDialog<String>(
      context: context,
      builder: (_) => const WhoAreYouDialog(),
    );
  }
  if (picked == null || !context.mounted) return;
  final member = ref
      .read(membersProvider)
      .value
      ?.where((m) => m.id == picked && m.active)
      .firstOrNull;
  if (member == null) return;
  final router = GoRouter.of(context);
  if (member.isChild) {
    ref.read(actingProfileProvider.notifier).select(member.id);
    await router.push<void>(Routes.settings);
    return;
  }
  if (!member.isGuardian &&
      !ref.read(serverSupportsProvider(featureAdultSettingsPin))) {
    context.showMessage(context.l10n.settingsPinServerUpdate);
    return;
  }
  final deviceKey = ref.read(deviceKeyProvider);
  final verified = await showDialog<PinVerified>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PinPadDialog(member: member, forSettings: true),
  );
  if (verified == null || !context.mounted) return;
  if (ref.read(deviceKeyProvider) != deviceKey ||
      ref.read(actingProfileProvider) != actor) {
    // The actor may have been cleared while the prompt was open.
    if (ref.read(deviceKeyProvider) == deviceKey && member.isGuardian) {
      ref.read(guardianVerifiedProvider.notifier).set(verified.verifiedUntil);
      guardianStepDown(ref);
    }
    return;
  }
  ref.read(actingProfileProvider.notifier).select(member.id);
  if (member.isGuardian) {
    ref.read(guardianVerifiedProvider.notifier).set(verified.verifiedUntil);
  }
  ref
      .read(settingsVisitProvider.notifier)
      .open(member.id, verified.verifiedUntil);
  await router.push<void>(Routes.settings);
}

/// "Who are you?" for a shared display: one big avatar per active member, names at the wall's
/// reading size (nothing under 24 px). Pops with the member's id, or null on Cancel.
class WhoAreYouDialog extends ConsumerWidget {
  const WhoAreYouDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final members = ref.watch(membersProvider);
    final theme = Theme.of(context);
    return AlertDialog(
      key: const ValueKey('who-are-you'),
      title: Text(l10n.actingWho, style: theme.textTheme.headlineMedium),
      content: SizedBox(
        width: 640,
        child: members.when(
          data: (list) => SingleChildScrollView(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: Tokens.space6,
              runSpacing: Tokens.space6,
              children: [
                for (final m in list.where((m) => m.active)) _Choice(member: m),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const SizedBox.shrink(),
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('who-are-you-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(minimumSize: const Size(96, 56)),
          child: Text(l10n.cancel, style: theme.textTheme.titleLarge),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    void pick() => Navigator.of(context).pop(member.id);
    return Semantics(
      button: true,
      focusable: true,
      onTap: pick,
      label: member.displayName,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('who-pick-${member.id}'),
        customBorder: const CircleBorder(),
        onTap: pick,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MemberCircle(member: member, size: 96),
            const SizedBox(height: Tokens.space2),
            SizedBox(
              width: 140,
              child: Text(
                member.displayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700, fontSize: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
