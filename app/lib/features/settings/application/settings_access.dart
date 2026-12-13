import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/data/step_up_repository.dart';
import 'package:wuselwall/features/identity/domain/models.dart';

/// What the person at this device may open under Einstellungen (specs/09).
enum SettingsAccess { full, own, none }

/// The adult who verified their PIN for this Settings visit. Changing the actor or
/// device clears the visit. The router also clears it on leaving Settings.
class SettingsVisit extends Notifier<String?> {
  Timer? _timer;

  @override
  String? build() {
    ref.watch(deviceKeyProvider);
    ref.watch(actingProfileProvider);
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void open(String profileId, DateTime expiresAt) {
    final remaining = expiresAt.difference(DateTime.now());
    if (remaining <= Duration.zero) return;
    _timer?.cancel();
    _timer = Timer(remaining, close);
    state = profileId;
  }

  void close() {
    _timer?.cancel();
    if (state == null) return;
    state = null;
    if (ref.read(guardianVerifiedProvider) == null) return;
    ref.read(guardianVerifiedProvider.notifier).set(null);
    unawaited(ref.read(stepUpRepositoryProvider).stepDown());
  }
}

final settingsVisitProvider = NotifierProvider<SettingsVisit, String?>(
  SettingsVisit.new,
);

final settingsAccessProvider = Provider<SettingsAccess>((ref) {
  final device = ref.watch(deviceProvider).value;
  if (device == null) return SettingsAccess.none;
  if (!device.deviceClass.isTapToSwitch) return SettingsAccess.full;
  final member = ref.watch(actingMemberProvider);
  if (member == null || !member.active) return SettingsAccess.none;
  if (member.isChild) return SettingsAccess.own;
  if (ref.watch(settingsVisitProvider) != member.id) return SettingsAccess.none;
  return member.isGuardian ? SettingsAccess.full : SettingsAccess.own;
});

/// The displays that offer a Settings gear while nobody is acting.
bool settingsCanChooseMember(DeviceInfo? device) =>
    device?.deviceClass == DeviceClass.kiosk ||
    (device?.deviceClass == DeviceClass.shared &&
        device?.register == UiRegister.adult);

final settingsGearVisibleProvider = Provider<bool>((ref) {
  final device = ref.watch(deviceProvider).value;
  return device?.deviceClass != DeviceClass.shared ||
      settingsCanChooseMember(device) ||
      ref.watch(actingProfileProvider) != null;
});
