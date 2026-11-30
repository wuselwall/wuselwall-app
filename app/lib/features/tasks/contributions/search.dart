import 'package:wuselwall/core/modules/family_module.dart';
import 'package:wuselwall/features/search/application/search_slots.dart';
import 'package:wuselwall/features/tasks/ui/task_search_rows.dart';

/// What this module adds to the `search` shell's slots (ADR-024): its section of the
/// results, in the order of the home's tabs.
final List<Contribution<Object?>> tasksSearchContributions = [
  searchSourceSlot.add(tasksSearchSource, order: 10),
];
