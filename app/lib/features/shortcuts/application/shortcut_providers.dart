import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/shortcuts/data/shortcut_repository.dart';

/// The id of this module (ADR-024): the family's switch is the setting `module.assistants`.
const assistantsModuleId = 'assistants';

/// Whether the family has Siri und Assistenten on. While it is off the server reads no key
/// and refuses every key's call, so the app asks for nothing either.
final assistantsOnProvider = Provider<bool>(
  (ref) => ref.watch(moduleOnProvider(assistantsModuleId)),
);

/// The household's shortcut keys, revoked ones included (shown greyed). Refetched on a
/// household change; keys are not broadcast, so the page refreshes itself. Empty, without
/// a call, while the family has the module off.
final shortcutTokensProvider = FutureProvider.autoDispose<List<ShortcutToken>>((
  ref,
) async {
  if (!ref.watch(assistantsOnProvider)) return const [];
  ref.watch(deviceKeyProvider);
  return (await ref.watch(shortcutRepositoryProvider).tokens()).unwrap();
});
