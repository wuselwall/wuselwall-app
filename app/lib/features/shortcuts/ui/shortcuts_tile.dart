import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/l10n/l10n.dart';

/// The way to the keys for Siri and other apps (specs/12), under Einstellungen →
/// Persönlich while the module is on.
class ShortcutsTile extends StatelessWidget {
  const ShortcutsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      key: const ValueKey('settings-shortcuts'),
      // Flush with the page's padding, as the other rows of a settings page.
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.hub_outlined),
      title: Text(l10n.shortcutTitle),
      subtitle: Text(l10n.shortcutSettingsSubtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(Routes.shortcuts),
    );
  }
}
