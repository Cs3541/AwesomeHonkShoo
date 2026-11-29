import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final _plugin = FlutterLocalNotificationsPlugin();
Future<void>? _initFuture;


Future<void> initializeLocalNotifications() => _initFuture ??= _initialize();

Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
        settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_notification'),
        ),
    );
}

const _details = NotificationDetails(
    android: AndroidNotificationDetails(
        'reminders',
        'Reminders',
        channelDescription: 'Scheduled reminders',
        importance: Importance.high,
        priority: Priority.high,
    ),
);



Future<bool> requestNotificationPermission() async {
  final android = _plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  return await android?.requestNotificationsPermission() ?? false;
}

Future<bool> showNotification({required int id, String title = 'Reminder', String body = '', }) async {
    if (!await requestNotificationPermission()) return false;
    await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
    );
    return true;
}

Future<bool> scheduleReminder({
  required int id,
  required DateTime when,
  String title = 'Reminder',
  String body = '',
}) async {
  if (!when.isAfter(DateTime.now())) {
    throw ArgumentError.value(when, 'when', 'Choose a future time');
  }
  if (!await requestNotificationPermission()) return false;

  await _plugin.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: tz.TZDateTime.from(when, tz.UTC),
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'reminders',
        'Reminders',
        channelDescription: 'Scheduled reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
  return true;
}

Future<void> cancelReminder(int id) => _plugin.cancel(id: id);
