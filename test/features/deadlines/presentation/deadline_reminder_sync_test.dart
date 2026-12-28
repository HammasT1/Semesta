import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/core/notifications/notification_gateway.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/settings/settings_store.dart';
import 'package:taxila_one/features/deadlines/data/drift_deadline_repository.dart';
import 'package:taxila_one/features/deadlines/domain/deadline_reminder_planner.dart';
import 'package:taxila_one/features/deadlines/presentation/deadline_reminders.dart';

import '../../../helpers/fake_notifications.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase demo;
  late AppDatabase personal;
  late FakeNotificationGateway gateway;
  late ProviderContainer container;

  final now = DateTime(2026, 10, 14, 10, 30);

  setUp(() async {
    demo = memoryDatabase();
    personal = memoryDatabase();
    await DemoSeeder(demo, now: now).seed();
    gateway = FakeNotificationGateway(permitted: true);
    container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(
          InMemorySettingsStore(const AppSettings(dataMode: DataMode.demo)),
        ),
        clockProvider.overrideWithValue(() => now),
        databaseProvider.overrideWith(
          (ref, mode) => mode == DataMode.demo ? demo : personal,
        ),
        notificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
    container.listen(deadlineReminderSyncProvider, (_, _) {});
  });

  tearDown(() async {
    await demo.close();
    await personal.close();
  });

  Future<DeadlineReminderState> sync() async {
    await pumpEventQueue();
    return await container.read(deadlineReminderSyncProvider.future);
  }

  test('schedules a one-time reminder per open deadline', () async {
    final state = await sync();
    // Eight demo deadlines: one done and one without a reminder.
    expect(state, (status: DeadlineReminderStatus.scheduled, count: 6));
    expect(gateway.scheduledOnce, hasLength(6));

    final portfolio = gateway.scheduledOnce.values.firstWhere(
      (n) => n.title == 'Responsive portfolio page',
    );
    expect(portfolio.at, DateTime(2026, 10, 14, 23, 59));
    expect(
      portfolio.body,
      matches(RegExp(r'^CS-309 · due Thu, Oct 15 11:59\sPM$')),
    );
    final id = portfolio.id - DeadlineReminderPlanner.idBase;
    expect(portfolio.payload, Routes.deadlineEdit(id));
  });

  test('finishing or deleting a deadline drops its reminder', () async {
    await sync();
    final ids = gateway.scheduledOnce.keys.toList()..sort();
    final repo = container.read(deadlineRepositoryProvider);
    await repo.setCompleted(ids[0] - DeadlineReminderPlanner.idBase, now);
    await repo.delete(ids[1] - DeadlineReminderPlanner.idBase);
    final state = await sync();
    expect(state.count, 4);
    expect(gateway.scheduledOnce.keys, isNot(contains(ids[0])));
    expect(gateway.scheduledOnce.keys, isNot(contains(ids[1])));
  });

  test('switching off cancels all, without touching class reminders', () async {
    await sync();
    gateway.scheduled[1000001] = const WeeklyNotification(
      id: 1000001,
      weekday: DateTime.monday,
      minuteOfDay: 470,
      title: 'Class',
      body: 'Room',
    );
    await container
        .read(appSettingsControllerProvider.notifier)
        .setDeadlineReminders(enabled: false);
    final state = await sync();
    expect(state.status, DeadlineReminderStatus.off);
    expect(gateway.scheduledOnce, isEmpty);
    expect(gateway.scheduled.keys, [1000001]);
  });

  test('blocked when the OS does not allow notifications', () async {
    gateway.permitted = false;
    final state = await sync();
    expect(state.status, DeadlineReminderStatus.blocked);
    expect(gateway.scheduledOnce, isEmpty);
  });

  test('a mode without deadlines has nothing to schedule', () async {
    await sync();
    await container
        .read(appSettingsControllerProvider.notifier)
        .setDataMode(DataMode.personal);
    final state = await sync();
    expect(state.status, DeadlineReminderStatus.none);
    expect(gateway.scheduledOnce, isEmpty);
  });
}
