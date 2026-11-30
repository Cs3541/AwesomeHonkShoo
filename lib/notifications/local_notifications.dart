import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final _plugin = FlutterLocalNotificationsPlugin();
Future<void>? _initFuture;

enum NotificationKind {
    sleepBased('sleep_based', 'Sleep Check-in', 'Reminder to take accountablility of sleep'),
    // centered around when you wake up/go to sleep. Reminder to actually track your sleep
    awareness('articles', 'Sleep Knowledge', 'interesting things to share'),
    // centered around being able to send auidence news and pertanent information about sleep!
    auth('auth', 'User events', 'user login, account creation, etc');
// any others...?

    const NotificationKind(this.channelId, this.channelName, this.description);
    final String channelId;
    final String channelName;
    final String description;
    }

Future<void> initializeLocalNotifications() => _initFuture ??= _initialize();

Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
        settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_notification'),
        ),
    );
}

NotificationDetails _detailsFor(NotificationKind kind) => NotificationDetails(
    android: AndroidNotificationDetails(
        kind.channelId,
        kind.channelName,
        channelDescription: kind.description, 
        importance: Importance.high,
        priority: Priority.high,
    ),
);



Future<bool> requestNotificationPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
}

Future<void> showNotification({
    required int id,
    required NotificationKind kind,
    String title = 'Reminder',
    String body = '', 
    }) async {
    if (!await requestNotificationPermission()) return ;
    await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _detailsFor(kind),
    );
}

Future<void> scheduleReminder({
    required int id,
    required NotificationKind kind,
    required DateTime when,
    String title = 'Reminder',
    String body = '',
}) async {
  if (!when.isAfter(DateTime.now())) {
    throw ArgumentError.value(when, 'when', 'Choose a future time');
  }
  if (!await requestNotificationPermission()) return;
  await _plugin.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: tz.TZDateTime.from(when, tz.UTC),
    notificationDetails: _detailsFor(kind),
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

Future<void> cancelReminder(int id) => _plugin.cancel(id: id);
