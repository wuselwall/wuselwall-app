import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/connectivity/connectivity_provider.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/realtime/household_channel.dart';
import 'package:wuselwall/core/server/server_providers.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/shopping/application/shopping_providers.dart';
import 'package:wuselwall/features/shopping/application/shopping_sync.dart';
import 'package:wuselwall/features/shopping/data/shopping_repository.dart';
import 'package:wuselwall/features/shopping/data/shopping_store.dart';
import 'package:wuselwall/features/shopping/domain/match_correction.dart';
import 'package:wuselwall/features/shopping/domain/shopping_item.dart';
import 'package:wuselwall/features/shopping/domain/shopping_sync_model.dart';

import '../support/fakes.dart';

/// A server that counts every call. [moduleOff] answers a batch as the server does for a
/// family that switched Einkaufen off (WW-MOD-001, hint module_off).
class CountingServer implements ShoppingRepository {
  int calls = 0;
  bool moduleOff = false;
  final applied = <String>[];
  List<ShoppingItem> rows = [item('m', 'Milch')];

  static const _lists = [
    ShoppingList(id: 'l1', name: 'Supermarkt', isDefault: true, openCount: 0),
  ];

  @override
  Future<Result<ShoppingSnapshot>> snapshot() async {
    calls++;
    return Ok(
      ShoppingSnapshot(
        items: moduleOff ? const [] : rows,
        lists: moduleOff ? const [] : _lists,
        categories: const [],
        catalog: const [],
      ),
    );
  }

  @override
  Future<Result<ApplyResult>> apply({
    required String? actor,
    required List<ShoppingOp> ops,
  }) async {
    calls++;
    if (moduleOff) return const Err(ValidationFailure(code: 'module_off'));
    applied.addAll(ops.map((o) => o.opId));
    return Ok(
      ApplyResult(
        results: [
          for (final o in ops) OpResult(opId: o.opId, status: 'applied'),
        ],
        items: rows,
      ),
    );
  }

  @override
  Future<Result<List<MatchCorrection>>> matchCorrections() async {
    calls++;
    return const Ok([]);
  }

  @override
  Future<Result<List<ShoppingItemMeal>>> itemMeals(String itemId) async {
    calls++;
    return const Ok([]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// The family's switches, changeable from the test.
class Switches extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {};

  // ignore: use_setters_to_change_properties
  void set(Map<String, bool> value) => state = value;
}

final switchesProvider = NotifierProvider<Switches, Map<String, bool>>(
  Switches.new,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CountingServer server;
  late MemoryShoppingStore store;
  late ProviderContainer container;

  Future<void> start({bool on = true}) async {
    container = ProviderContainer(
      overrides: [
        deviceProvider.overrideWithValue(AsyncData(device())),
        shoppingRepositoryProvider.overrideWithValue(server),
        shoppingStoreProvider.overrideWithValue(store),
        connectivityProvider.overrideWith((ref) => const Stream.empty()),
        householdInvalidationsProvider.overrideWith(
          (ref, id) => const Stream<Invalidation>.empty(),
        ),
        moduleSwitchesProvider.overrideWith(
          (ref) => ref.watch(switchesProvider),
        ),
        serverSupportsProvider.overrideWith((ref, feature) => true),
      ],
    );
    addTearDown(container.dispose);
    if (!on) container.read(switchesProvider.notifier).set({'shopping': false});
    container.listen(shoppingSyncProvider, (_, _) {});
    await pumpEventQueue();
  }

  void switchShopping({required bool on}) =>
      container.read(switchesProvider.notifier).set({'shopping': on});

  const leftOver = CheckItemOp(
    opId: 'left-over',
    actor: null,
    itemId: 'm',
    checked: true,
  );

  setUp(() {
    server = CountingServer();
    store = MemoryShoppingStore();
  });

  test('off: the list reads empty and nothing asks the server', () async {
    await start(on: false);

    final view = container.read(shoppingViewProvider);
    expect(view.hasValue, isTrue, reason: 'empty, not loading or an error');
    expect(view.value!.items, isEmpty);
    expect(view.value!.lists, isEmpty);
    expect(container.read(currentListProvider).value, isNull);
    expect(await container.read(matchCorrectionsProvider.future), isEmpty);
    expect(
      await container.read(shoppingItemMealsProvider('m').future),
      isEmpty,
    );
    expect(container.read(shoppingStartSupportedProvider), isFalse);
    expect(server.calls, 0);
  });

  test('off: a change made meanwhile changes nothing', () async {
    await start(on: false);
    await container
        .read(shoppingSyncProvider.notifier)
        .add(actor: null, listId: 'l1', name: 'Brot');
    await container.read(shoppingSyncProvider.notifier).sync();
    expect(container.read(shoppingSyncProvider).outbox, isEmpty);
    expect(await store.readOutbox('h1'), isEmpty);
    expect(server.calls, 0);
  });

  test('off: the outbox waits on the device and is sent when Einkaufen is on '
      'again', () async {
    await store.append('h1', leftOver);
    await start(on: false);

    expect(server.calls, 0);
    expect(await store.readOutbox('h1'), hasLength(1));

    switchShopping(on: true);
    container.read(shoppingSyncProvider);
    await pumpEventQueue();

    expect(server.applied, ['left-over']);
    expect(await store.readOutbox('h1'), isEmpty);
    expect(
      container.read(shoppingViewProvider).value!.items.single.name,
      'Milch',
    );
  });

  test('switched off before the device knew: the refused outbox is kept, '
      'not dropped and not retried', () async {
    await start();
    server.moduleOff = true;
    await container
        .read(shoppingSyncProvider.notifier)
        .check(actor: null, itemId: 'm', checked: true);
    await pumpEventQueue();

    final state = container.read(shoppingSyncProvider);
    expect(state.outbox, hasLength(1), reason: 'kept for when it is on again');
    expect(await store.readOutbox('h1'), hasLength(1));
    expect(state.rejection, isNull, reason: 'nothing was dropped');
    expect(state.syncing, isFalse);

    // The settings then say so: the sync stops asking.
    switchShopping(on: false);
    container.read(shoppingSyncProvider);
    await pumpEventQueue();
    final calls = server.calls;
    await container.read(shoppingSyncProvider.notifier).sync();
    expect(server.calls, calls);
    expect(await store.readOutbox('h1'), hasLength(1));
  });

  test('on: nothing changes', () async {
    await start();
    expect(
      container.read(shoppingViewProvider).value!.items.single.name,
      'Milch',
    );
    expect(container.read(shoppingStartSupportedProvider), isTrue);
    expect(server.calls, greaterThan(0));
  });
}
