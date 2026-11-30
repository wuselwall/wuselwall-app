import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/shortcuts/application/shortcut_providers.dart';
import 'package:wuselwall/features/shortcuts/data/shortcut_repository.dart';
import 'package:wuselwall/features/shortcuts/ui/shortcuts_page.dart';

import '../support/fakes.dart';

/// Records every key call; the key it creates is fixed so the dialog is predictable.
class FakeShortcutRepository implements ShortcutRepository {
  FakeShortcutRepository({this.tokensList = const []});

  final List<ShortcutToken> tokensList;
  final created =
      <({String? actor, String? profileId, String label, KeyKind kind})>[];
  final revoked = <({String? actor, String id})>[];
  var reads = 0;

  @override
  Future<Result<List<ShortcutToken>>> tokens() async {
    reads++;
    return Ok(tokensList);
  }

  @override
  Future<Result<CreatedShortcutToken>> create({
    required String? actor,
    required String? profileId,
    required String label,
    KeyKind kind = KeyKind.shortcut,
  }) async {
    created.add((actor: actor, profileId: profileId, label: label, kind: kind));
    return Ok(
      CreatedShortcutToken(
        id: 's-new',
        token: kind == KeyKind.assistant ? 'wwa_key456' : 'wws_key123',
      ),
    );
  }

  @override
  Future<Result<void>> revoke({
    required String? actor,
    required String id,
  }) async {
    revoked.add((actor: actor, id: id));
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

ShortcutToken _token({
  String id = 's1',
  String label = 'iPhone',
  String profileId = guardianId,
  DateTime? revokedAt,
}) => ShortcutToken(
  id: id,
  profileId: profileId,
  label: label,
  createdAt: DateTime(2026, 10, 1),
  lastUsedAt: DateTime.now().subtract(const Duration(hours: 3)),
  useCount: 12,
  revokedAt: revokedAt,
);

Future<void> _open(
  WidgetTester tester,
  FakeShortcutRepository keys, {
  String? profileId = guardianId,
  Locale locale = const Locale('de'),
  List<Override> overrides = const [],

  /// Opens the page itself, past the router: while the module is off the router has
  /// no such page (ADR-024), and the page still guards itself.
  bool direct = false,
}) async {
  await pumpApp(
    tester,
    locale: locale,
    size: const Size(390, 844),
    overrides: [
      ...baseOverrides(
        identity: FakeIdentityRepository(current: device(profileId: profileId)),
      ),
      shortcutRepositoryProvider.overrideWithValue(keys),
      ...overrides,
    ],
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  if (direct) {
    final navigator = container
        .read(routerProvider)
        .routerDelegate
        .navigatorKey
        .currentState!;
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const ShortcutsPage()),
      ),
    );
  } else {
    container.read(routerProvider).go(Routes.shortcuts);
  }
  await tester.pumpAndSettle();
}

void main() {
  test('shortcutsAddress is the function under the server', () {
    expect(
      shortcutsAddress('https://api.example.org/'),
      'https://api.example.org/functions/v1/shortcuts',
    );
    expect(
      shortcutsAddress('https://api.example.org'),
      'https://api.example.org/functions/v1/shortcuts',
    );
  });

  test('a row of api.shortcut_tokens parses, revoked or not', () {
    final t = ShortcutToken.fromJson({
      'id': 's1',
      'profile_id': kidId,
      'label': 'iPad',
      'created_at': '2026-10-01T08:00:00Z',
      'last_used_at': null,
      'use_count': 0,
      'revoked_at': '2026-10-02T08:00:00Z',
    });
    expect(t.profileId, kidId);
    expect(t.lastUsedAt, isNull);
    expect(t.revoked, isTrue);
  });

  testWidgets('a guardian creates a key for a child and sees it once', (
    tester,
  ) async {
    final keys = FakeShortcutRepository();
    await _open(tester, keys);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Annas iPad');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Anna'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Schlüssel erstellen'));
    await tester.pumpAndSettle();

    expect(keys.created, [
      (
        actor: guardianId,
        profileId: kidId,
        label: 'Annas iPad',
        kind: KeyKind.shortcut,
      ),
    ]);
    expect(find.text('Schlüssel für Anna'), findsOneWidget);
    final shown = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .map((w) => w.data)
        .toList();
    expect(shown, contains('wws_key123'));
    expect(shown, contains('http://localhost/functions/v1/shortcuts'));
  });

  testWidgets('a key is the guardian\'s own unless someone else is chosen', (
    tester,
  ) async {
    final keys = FakeShortcutRepository();
    await _open(tester, keys);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'iPhone');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Schlüssel erstellen'));
    await tester.pumpAndSettle();

    expect(keys.created.single.profileId, guardianId);
  });

  testWidgets('a member sees their own keys and chooses nobody else', (
    tester,
  ) async {
    final keys = FakeShortcutRepository(
      tokensList: [
        _token(label: 'Papas iPhone'),
        _token(id: 's2', label: 'Annas iPad', profileId: kidId),
      ],
    );
    await _open(tester, keys, profileId: kidId);

    expect(find.text('Annas iPad'), findsOneWidget);
    expect(find.text('Papas iPhone'), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Mein iPad');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Schlüssel erstellen'));
    await tester.pumpAndSettle();
    expect(keys.created.single.profileId, kidId);
  });

  testWidgets('revoking asks first, and a revoked key has no button', (
    tester,
  ) async {
    final keys = FakeShortcutRepository(
      tokensList: [
        _token(),
        _token(id: 's2', label: 'Altes iPhone', revokedAt: DateTime(2026, 10)),
      ],
    );
    await _open(tester, keys);

    expect(find.textContaining('Papa · 12 Abfragen'), findsNWidgets(2));
    expect(find.textContaining('Zuletzt benutzt: vor 3 Std.'), findsOneWidget);
    expect(find.textContaining('Gesperrt'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Sperren'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Sperren'));
    await tester.pumpAndSettle();
    expect(keys.revoked, isEmpty, reason: 'confirmation comes first');
    await tester.tap(find.widgetWithText(FilledButton, 'Sperren'));
    await tester.pumpAndSettle();
    expect(keys.revoked, [(actor: guardianId, id: 's1')]);
  });

  for (final language in ['de', 'en', 'fr', 'es']) {
    testWidgets('only automation setup is offered in $language', (
      tester,
    ) async {
      final locale = Locale(language);
      final l10n = lookupAppLocalizations(locale);
      final keys = FakeShortcutRepository();
      await _open(tester, keys, locale: locale);
      expect(find.text(l10n.shortcutTitle), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(SegmentedButton<KeyKind>), findsNothing);
      expect(find.text(l10n.shortcutKindAssistant), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Phone');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, l10n.shortcutCreate));
      await tester.pumpAndSettle();
      expect(keys.created.single.kind, KeyKind.shortcut);
      final shown = tester
          .widgetList<SelectableText>(find.byType(SelectableText))
          .map((w) => w.data);
      expect(shown, contains('http://localhost/functions/v1/shortcuts'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a child is offered shortcut keys only', (tester) async {
    await _open(tester, FakeShortcutRepository(), profileId: kidId);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('KI-Assistent'), findsNothing);
  });

  testWidgets('existing assistant keys are excluded from the automation page', (
    tester,
  ) async {
    await _open(
      tester,
      FakeShortcutRepository(
        tokensList: [
          _token(),
          ShortcutToken(
            id: 'a1',
            profileId: guardianId,
            label: 'Claude',
            createdAt: DateTime(2026, 10, 2),
            useCount: 0,
            kind: KeyKind.assistant,
          ),
        ],
      ),
    );
    expect(find.text('iPhone'), findsOneWidget);
    expect(find.text('Claude'), findsNothing);
    expect(find.text('KI-Assistenten'), findsNothing);
    expect(find.byIcon(Icons.smart_toy_outlined), findsNothing);
  });

  test('mcpAddress is the mcp function under the server', () {
    expect(
      mcpAddress('https://api.example.org/'),
      'https://api.example.org/functions/v1/mcp',
    );
  });

  test('a row without kind (an older server) is a shortcut key', () {
    final t = ShortcutToken.fromJson({
      'id': 's1',
      'profile_id': kidId,
      'label': 'iPad',
      'created_at': '2026-10-01T08:00:00Z',
      'use_count': 0,
    });
    expect(t.kind, KeyKind.shortcut);
  });

  group('Siri und Assistenten switched off (ADR-024)', () {
    final off = moduleSwitchesProvider.overrideWithValue(const {
      'assistants': false,
    });

    test('the keys read as none, without a call', () async {
      final keys = FakeShortcutRepository(tokensList: [_token()]);
      final c = ProviderContainer(
        overrides: [shortcutRepositoryProvider.overrideWithValue(keys), off],
      );
      addTearDown(c.dispose);
      expect(c.read(assistantsOnProvider), isFalse);
      expect(await c.read(shortcutTokensProvider.future), isEmpty);
      expect(keys.reads, 0);
    });

    test('another module off leaves the keys alone', () async {
      final keys = FakeShortcutRepository(tokensList: [_token()]);
      final c = ProviderContainer(
        overrides: [
          shortcutRepositoryProvider.overrideWithValue(keys),
          moduleSwitchesProvider.overrideWithValue(const {'tasks': false}),
          deviceKeyProvider.overrideWithValue((
            deviceId: 'd1',
            deviceClass: null,
            profileId: null,
          )),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(assistantsOnProvider), isTrue);
      expect(await c.read(shortcutTokensProvider.future), hasLength(1));
      expect(keys.reads, 1);
    });

    for (final language in ['de', 'en', 'fr', 'es']) {
      testWidgets('the page says so and offers nothing in $language', (
        tester,
      ) async {
        final locale = Locale(language);
        final l10n = lookupAppLocalizations(locale);
        final keys = FakeShortcutRepository(tokensList: [_token()]);
        await _open(
          tester,
          keys,
          locale: locale,
          overrides: [off],
          direct: true,
        );
        expect(find.text(l10n.shortcutTitle), findsOneWidget);
        expect(find.text(l10n.moduleOffNote), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.text(l10n.shortcutNew), findsNothing);
        expect(find.textContaining('iPhone'), findsNothing);
        expect(keys.reads, 0);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
