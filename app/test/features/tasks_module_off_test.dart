import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wuselwall/app/modules.dart';
import 'package:wuselwall/core/supabase/supabase_providers.dart';
import 'package:wuselwall/features/tasks/application/tasks_providers.dart';
import 'package:wuselwall/features/tasks/data/tasks_repository.dart';

import '../support/fake_tasks.dart';
import '../support/fakes.dart';

/// Ämtli switched off by the family (ADR-024): the module's readers get nothing, and
/// nothing of the module asks the server.
void main() {
  FakeTasksApi seeded() => FakeTasksApi(
    tables: {
      'task_definitions': [definitionRow(id: 'd1', title: 'Tisch decken')],
      'task_instances': [
        instanceRow(id: 'i1', title: 'Tisch decken', assignee: 'kid'),
      ],
      'point_balances': [
        {'profile_id': 'kid', 'balance': 7},
      ],
      'rewards': [
        {
          'id': 'r1',
          'title': 'Glace',
          'cost_points': 5,
          'requires_approval': true,
          'is_active': true,
        },
      ],
    },
  );

  ProviderContainer container(FakeTasksApi api, {required bool on}) {
    final c = ProviderContainer(
      overrides: [
        ...baseOverrides(identity: FakeIdentityRepository(current: device())),
        apiClientProvider.overrideWithValue(api),
        moduleSwitchesProvider.overrideWithValue({'tasks': on}),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> readAll(ProviderContainer c) async {
    // Kept alive while they load: they are autoDispose.
    final subs = [
      c.listen(tasksTodayProvider, (_, _) {}),
      c.listen(taskDefinitionsProvider, (_, _) {}),
      c.listen(taskTitleHistoryProvider, (_, _) {}),
      c.listen(pendingVerificationsProvider, (_, _) {}),
      c.listen(pointBalancesProvider, (_, _) {}),
      c.listen(pointLedgerProvider, (_, _) {}),
      c.listen(rewardsProvider, (_, _) {}),
      c.listen(redemptionsProvider, (_, _) {}),
      c.listen(streaksProvider, (_, _) {}),
    ];
    await Future.wait([
      c.read(tasksTodayProvider.future),
      c.read(taskDefinitionsProvider.future),
      c.read(taskTitleHistoryProvider.future),
      c.read(pendingVerificationsProvider.future),
      c.read(pointBalancesProvider.future),
      c.read(pointLedgerProvider.future),
      c.read(rewardsProvider.future),
      c.read(redemptionsProvider.future),
      c.read(streaksProvider.future),
    ]);
    addTearDown(() {
      for (final s in subs) {
        s.close();
      }
    });
  }

  test('on: the providers read the module from the server', () async {
    final api = seeded();
    final c = container(api, on: true);
    await readAll(c);

    expect(c.read(tasksTodayProvider).value, hasLength(1));
    expect(c.read(pointBalancesProvider).value, {'kid': 7});
    expect(c.read(rewardsProvider).value, hasLength(1));
    expect(
      api.calls.where((call) => call.name.startsWith('view:')),
      isNotEmpty,
    );
  });

  test('off: every provider is empty and the server is not asked', () async {
    final api = seeded();
    final c = container(api, on: false);
    await readAll(c);

    expect(c.read(tasksTodayProvider).value, isEmpty);
    expect(c.read(taskDefinitionsProvider).value, isEmpty);
    expect(c.read(taskTitleHistoryProvider).value, isEmpty);
    expect(c.read(pendingVerificationsProvider).value, isEmpty);
    expect(c.read(pointBalancesProvider).value, isEmpty);
    expect(c.read(pointLedgerProvider).value, isEmpty);
    expect(c.read(rewardsProvider).value, isEmpty);
    expect(c.read(redemptionsProvider).value, isEmpty);
    expect(c.read(streaksProvider).value, isEmpty);
    expect(c.read(guardianApprovalsProvider).total, 0);
    expect(api.calls, isEmpty);
  });

  test('off: the reminders and the shells that read the repository get '
      'nothing', () async {
    final api = seeded();
    final c = container(api, on: false);
    final repository = c.read(tasksRepositoryProvider);

    expect(repository, isA<SwitchedOffTasksRepository>());
    final day = await repository.instancesOn(DateTime(2026, 10, 14));
    expect(day.unwrap(), isEmpty);
    expect((await repository.balances()).unwrap(), isEmpty);
    expect(api.calls, isEmpty);
  });

  test('switching Ämtli on again reads the module again', () async {
    final api = seeded();
    final switches = NotifierProvider<_Switch, bool>(_Switch.new);
    final c = ProviderContainer(
      overrides: [
        ...baseOverrides(identity: FakeIdentityRepository(current: device())),
        apiClientProvider.overrideWithValue(api),
        moduleSwitchesProvider.overrideWith(
          (ref) => {'tasks': ref.watch(switches)},
        ),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(tasksTodayProvider, (_, _) {});
    addTearDown(sub.close);

    expect(await c.read(tasksTodayProvider.future), isEmpty);
    expect(api.calls, isEmpty);

    c.read(switches.notifier).on();
    expect(await c.read(tasksTodayProvider.future), hasLength(1));
    expect(api.named('view:task_instances'), hasLength(1));
  });
}

class _Switch extends Notifier<bool> {
  @override
  bool build() => false;

  void on() => state = true;
}
