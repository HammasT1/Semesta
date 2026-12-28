import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/settings/settings_store.dart';
import 'package:taxila_one/features/timetable/domain/class_reminder_planner.dart';
import 'package:taxila_one/features/timetable/presentation/class_reminders.dart';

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
          InMemorySettingsStore(
            const AppSettings(dataMode: DataMode.demo, classReminders: true),
          ),
        ),
        clockProvider.overrideWithValue(() => now),
        databaseProvider.overrideWith(
          (ref, mode) => mode == DataMode.demo ? demo : personal,
        ),
        notificationGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
    // The app listens for its whole life; without a listener Riverpod pauses
    // the provider and database changes would not reach it.
    container.listen(classReminderSyncProvider, (_, _) {});
  });

  tearDown(() async {
    await demo.close();
    await personal.close();
  });

  Future<ClassReminderState> sync() async {
    // Let database streams deliver any change before reading.
    await pumpEventQueue();
    return await container.read(classReminderSyncProvider.future);
  }

  AppSettingsController settings() =>
      container.read(appSettingsControllerProvider.notifier);

  test(
    'schedules one weekly reminder per class with course and room',
    () async {
      final state = await sync();
      expect(state.status, ClassReminderStatus.scheduled);
      expect(state.count, 15);
      expect(state.exact, isTrue);
      expect(gateway.scheduled, hasLength(15));

      final osLab = gateway.scheduled.values.firstWhere(
        (n) => n.title.startsWith('CS-303') && n.weekday == DateTime.monday,
      );
      expect(osLab.title, 'CS-303 in 10 min');
      expect(osLab.minuteOfDay, 14 * 60 - 10);
      // intl puts a narrow no-break space before "PM".
      expect(
        osLab.body,
        matches(RegExp(r'^Operating Systems at 2:00\sPM, OS Lab$')),
      );
      expect(osLab.payload, '/timetable');
    },
  );

  test('changing the lead time moves every reminder', () async {
    await sync();
    await settings().setClassReminderLead(30);
    await sync();
    final osLab = gateway.scheduled.values.firstWhere(
      (n) => n.title.startsWith('CS-303') && n.weekday == DateTime.monday,
    );
    expect(osLab.minuteOfDay, 14 * 60 - 30);
    expect(gateway.scheduled, hasLength(15));
  });

  test('a deleted class loses its reminder', () async {
    await sync();
    final slot = await demo.select(demo.timetableSlots).get();
    await (demo.delete(
      demo.timetableSlots,
    )..where((s) => s.id.equals(slot.first.id))).go();
    await sync();
    expect(gateway.scheduled, hasLength(14));
    expect(
      gateway.scheduled.containsKey(
        ClassReminderPlanner.idBase + slot.first.id,
      ),
      isFalse,
    );
  });

  test('turning reminders off cancels them all', () async {
    await sync();
    await settings().setClassReminders(enabled: false);
    final state = await sync();
    expect(state.status, ClassReminderStatus.off);
    expect(gateway.scheduled, isEmpty);
  });

  test('blocked permission schedules nothing and says so', () async {
    await sync();
    gateway.permitted = false;
    container.invalidate(classReminderSyncProvider);
    final state = await sync();
    expect(state.status, ClassReminderStatus.blocked);
    expect(gateway.scheduled, isEmpty);
  });

  test('without exact alarms, still schedules but reports inexact', () async {
    gateway.exact = false;
    final state = await sync();
    expect(state.count, 15);
    expect(state.exact, isFalse);
  });

  test('switching to an empty personal mode clears demo reminders', () async {
    await sync();
    await settings().setDataMode(DataMode.personal);
    final state = await sync();
    expect(state.count, 0);
    expect(gateway.scheduled, isEmpty);
  });

  test('other notification ids are left alone', () async {
    await sync();
    gateway.scheduled[42] = gateway.scheduled.values.first;
    await settings().setClassReminders(enabled: false);
    await sync();
    expect(gateway.scheduled.keys, [42]);
  });
}
