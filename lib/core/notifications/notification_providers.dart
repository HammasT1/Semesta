import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/notifications/notification_gateway.dart';

part 'notification_providers.g.dart';

/// Overridden at startup with the real gateway, and in tests with a fake.
@Riverpod(keepAlive: true)
NotificationGateway notificationGateway(Ref ref) =>
    throw StateError('notificationGatewayProvider was not overridden');

/// The phone's time zone if it differs from the campus zone, else `null`.
@Riverpod(keepAlive: true)
String? foreignDeviceTimeZone(Ref ref) => null;
