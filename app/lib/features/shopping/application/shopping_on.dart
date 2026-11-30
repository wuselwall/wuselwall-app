import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/features/shopping/shopping_module.dart';

/// Whether the family has Einkaufen on (ADR-024). While it is off, this module's providers
/// answer their empty value without asking the server, the outbox sends nothing and the
/// trip notice says nothing. A server without the switch counts as on.
final shoppingOnProvider = Provider<bool>(
  (ref) => ref.watch(moduleOnProvider(shoppingModuleId)),
);
