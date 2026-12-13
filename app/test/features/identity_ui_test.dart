import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/ui/week_board_page.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';

import '../support/fakes.dart';

void main() {
  /// A shared kid device: the avatars and the shopping list are on the home page.
  Future<ProviderContainer> pumpShared(
    WidgetTester t, {
    FakeIdentityRepository? identity,
    FakeShoppingRepository? shopping,
  }) => pumpApp(
    t,
    overrides: [
      ...baseOverrides(
        identity:
            identity ??
            FakeIdentityRepository(
              current: device(
                deviceClass: DeviceClass.shared,
                register: UiRegister.kid,
              ),
            ),
        shopping: shopping ?? FakeShoppingRepository([item('1', 'Milch')]),
      ),
      // The kid home reads the week board for tonight's meal; a fixed board keeps the
      // wall's refetch timers out of these shared-device tests.
      boardProvider.overrideWith(_StaticBoard.new),
    ],
  );

  /// The kiosk home: the week board, no avatars, no app bar. The wall is landscape.
  Future<ProviderContainer> pumpKiosk(WidgetTester t) => pumpApp(
    t,
    size: const Size(1920, 1200),
    overrides: baseOverrides(
      identity: FakeIdentityRepository(
        current: device(
          deviceClass: DeviceClass.kiosk,
          register: UiRegister.kiosk,
        ),
      ),
      shopping: FakeShoppingRepository([item('1', 'Milch')]),
    ),
  );

  testWidgets('tap-to-switch: tapping an avatar changes the acting profile', (
    t,
  ) async {
    final container = await pumpShared(t);
    expect(container.read(actingProfileProvider), isNull);
    // Mein Tag shows its own big picker without the bar; the shopping list, open
    // to everyone, keeps the bar.
    expect(find.text('Wer bist du?'), findsNothing);
    await t.tap(find.text('Einkaufen'));
    await t.pumpAndSettle();
    expect(find.text('Wer bist du?'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('avatar-$kidId')));
    await t.pump();
    expect(container.read(actingProfileProvider), kidId);
  });

  testWidgets('the kiosk home shows Calendar and the profile picker', (
    t,
  ) async {
    final container = await pumpKiosk(t);
    expect(find.byType(WeekBoardPage), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-$kidId')), findsOneWidget);
    // No app bar with its actions: the board's header has the one gear.
    expect(find.byType(AppBar), findsNothing);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    await unmountApp(t, container);
  });

  testWidgets('the kiosk reverts to nobody after 60 s without touch', (
    t,
  ) async {
    final container = await pumpKiosk(t);
    container.read(actingProfileProvider.notifier).select(kidId);
    await t.pump();
    expect(container.read(actingProfileProvider), kidId);

    await t.pump(const Duration(seconds: 59));
    expect(container.read(actingProfileProvider), kidId);
    await t.pump(const Duration(seconds: 2));
    expect(container.read(actingProfileProvider), isNull);
    await unmountApp(t, container);
  });

  testWidgets('every write names the acting profile', (t) async {
    final shopping = FakeShoppingRepository([item('1', 'Milch')]);
    await pumpShared(t, shopping: shopping);
    // On the kid home the list is its own tab, with the bar to say who is here.
    await t.tap(find.text('Einkaufen'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('avatar-$kidId')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('shopping-start')));
    await t.pumpAndSettle();

    await t.tap(find.text('Milch'));
    // A tick settles for a moment before it is sent (see shopping_page's _ItemList).
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(shopping.toggles.single, (actor: kidId, id: '1'));
  });

  Future<void> enter(WidgetTester t, String digits) async {
    for (final d in digits.split('')) {
      await t.tap(find.widgetWithText(OutlinedButton, d));
      await t.pump();
    }
    await t.pumpAndSettle();
  }

  group('PIN pad', () {
    Future<ProviderContainer> openSharedSettings(
      WidgetTester t,
      FakeIdentityRepository identity,
    ) async {
      final container = await pumpShared(t, identity: identity);
      container.read(actingProfileProvider.notifier).select(guardianId);
      await t.pump();
      await t.tap(find.byTooltip('Einstellungen'));
      await t.pumpAndSettle();
      return container;
    }

    FakeIdentityRepository sharedIdentity() => FakeIdentityRepository(
      current: device(
        deviceClass: DeviceClass.shared,
        register: UiRegister.kid,
      ),
    );

    testWidgets('opening Settings on a shared device asks for the PIN', (
      t,
    ) async {
      await openSharedSettings(t, sharedIdentity());
      expect(find.text('PIN für Einstellungen'), findsOneWidget);
      expect(find.byKey(const ValueKey('settings-group-family')), findsNothing);
    });

    testWidgets('digits are never echoed, only dots', (t) async {
      await openSharedSettings(t, sharedIdentity());
      await t.tap(find.widgetWithText(OutlinedButton, '7'));
      await t.pump();
      // The pad's own "7" key is the only "7" on screen; entering it adds no text.
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('a wrong PIN reports the attempts left and clears the dots', (
      t,
    ) async {
      final identity = sharedIdentity();
      await openSharedSettings(t, identity);
      await enter(t, '111111');
      expect(identity.pinAttempts, ['111111']);
      expect(find.text('Falsche PIN. Noch 8 Versuche.'), findsOneWidget);
    });

    testWidgets(
      'a correct PIN closes the pad and unlocks the guardian window',
      (t) async {
        final identity = sharedIdentity()
          ..pinResult = PinVerified(
            DateTime.now().add(const Duration(minutes: 15)),
          );
        final container = await openSharedSettings(t, identity);
        await enter(t, '123456');
        expect(find.text('PIN für Einstellungen'), findsNothing);
        await openSettingsGroup(t, SettingsGroup.family);
        await t.tap(find.byKey(const ValueKey('settings-members')));
        await t.pumpAndSettle();
        await t.tap(find.byIcon(Icons.person_add_alt_1));
        await t.pumpAndSettle();
        expect(find.text('PIN für Eltern'), findsNothing);
        expect(find.text('Mitglied hinzufügen'), findsWidgets);
        expect(identity.pinAttempts, ['123456']);
        await unmountApp(t, container);
      },
    );

    // A member's own phone still opens the whole of Einstellungen; a shared device
    // shows a non-guardian only their own page (settings_shared_device_test.dart).
    testWidgets('a member cannot start a guardian action', (t) async {
      await pumpApp(
        t,
        overrides: [
          ...baseOverrides(
            identity: FakeIdentityRepository(current: device(profileId: kidId)),
            shopping: FakeShoppingRepository([item('1', 'Milch')]),
          ),
          boardProvider.overrideWith(_StaticBoard.new),
        ],
      );
      await t.tap(find.byTooltip('Einstellungen'));
      await t.pumpAndSettle();
      await openSettingsGroup(t, SettingsGroup.family);
      await t.tap(find.byKey(const ValueKey('settings-members')));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.person_add_alt_1));
      await t.pumpAndSettle();
      expect(find.text('PIN für Eltern'), findsNothing);
      expect(find.text('Das darf nur ein Elternteil.'), findsOneWidget);
    });
  });
  testWidgets(
    'a family tablet remembers Calendar and returns to it from a visit',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final identity = FakeIdentityRepository(
        current: device(
          deviceClass: DeviceClass.shared,
          register: UiRegister.adult,
        ),
        pinResult: PinVerified(DateTime.now().add(const Duration(minutes: 5))),
      );
      Future<ProviderContainer> pumpTablet() => pumpApp(
        t,
        size: const Size(1024, 768),
        overrides: baseOverrides(identity: identity),
      );

      final container = await pumpTablet();
      expect(find.byType(WeekBoardPage), findsNothing);
      await t.tap(find.byIcon(Icons.more_horiz));
      await t.pumpAndSettle();
      await t.tap(find.text('Kalender'));
      await t.pumpAndSettle();
      expect(find.byType(WeekBoardPage), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('avatar-$guardianId')));
      await t.pumpAndSettle();
      expect(container.read(actingProfileProvider), guardianId);
      expect(find.byType(WeekBoardPage), findsNothing);
      await t.tap(find.byTooltip('Einstellungen'));
      await t.pumpAndSettle();
      await enter(t, '123456');
      expect(
        container
            .read(routerProvider)
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        Routes.settings,
      );

      await t.pump(const Duration(seconds: 61));
      await t.pumpAndSettle();
      expect(container.read(actingProfileProvider), isNull);
      expect(find.byType(WeekBoardPage), findsOneWidget);
      await unmountApp(t, container);

      final restarted = await pumpTablet();
      expect(find.byType(WeekBoardPage), findsOneWidget);
      await unmountApp(t, restarted);
    },
  );
}

class _StaticBoard extends BoardNotifier {
  @override
  BoardSnapshot build() =>
      BoardSnapshot(board: emptyWeekBoard(), fetchedAt: DateTime.now());
}
