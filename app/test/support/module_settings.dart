import 'package:wuselwall/core/modules/family_module.dart';

/// The eight modules of ADR-024 that are on by default, in the app's order. Pocket money
/// (specs/31), off by default, is added where a test means it.
const allModuleIds = [
  'school',
  'tasks',
  'meals',
  'shopping',
  'trips',
  'rituals',
  'services',
  'assistants',
];

/// The household rows of `api.settings` for the switches `module.<id>` of [ids], as the
/// server answers them. [defaults] sets a switch's catalogue default (on otherwise) and
/// [values] its current value (the default otherwise), for a family just created or one
/// that changed something.
List<Map<String, dynamic>> moduleSettingRows({
  List<String> ids = allModuleIds,
  Map<String, bool> defaults = const {},
  Map<String, bool> values = const {},
}) => [
  for (final id in ids)
    {
      'key': moduleSettingKey(id),
      'scope': 'household',
      'type': 'boolean',
      'constraints': const <String, dynamic>{},
      'self_service': false,
      'default_value': defaults[id] ?? true,
      'value': values[id] ?? defaults[id] ?? true,
      'is_default': !values.containsKey(id),
      'profile_id': null,
      'device_id': null,
    },
];
