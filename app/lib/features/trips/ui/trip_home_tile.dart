import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/services/application/service_providers.dart';
import 'package:wuselwall/features/trips/application/trip_providers.dart';
import 'package:wuselwall/features/trips/ui/trip_home_editor.dart';

/// The home place under Einstellungen → Familie (specs/30 "Discovery"): where it is now,
/// and a tap opens the same editor as on the page Wetter und Karten, so a family without
/// that module sets it too.
class TripHomeTile extends ConsumerWidget {
  const TripHomeTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final home = ref.watch(tripHomeProvider).value;
    return ListTile(
      key: const ValueKey('settings-trip-home'),
      // Flush with the page's padding, as the other rows of a settings page.
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.home_work_outlined),
      title: Text(l10n.tripHomeSettingsTitle),
      subtitle: Text(home?.name ?? l10n.tripHomeNotSet),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => unawaited(_open(context)),
    );
  }

  Future<void> _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Tokens.space4,
          0,
          Tokens.space4,
          Tokens.space4,
        ),
        child: Consumer(
          builder: (_, ref, _) =>
              TripHomeEditor(canEdit: ref.watch(actingGuardianProvider)),
        ),
      ),
    ),
  );
}
