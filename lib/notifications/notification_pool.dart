import './local_notifications.dart';
import '../presenters/auth_presenter.dart';

final AuthPresenter _presenter = AuthPresenter();

Future<void> scheduleAllNotifications() async {
    final now = DateTime.now();
    final info = await _presenter.getAccountInfo();
    final timed = [
    (id: 2001, kind: NotificationKind.sleepBased, when: DateTime(now.year, now.month, now.day, info?.sleepStart.hour ?? 20, info?.sleepStart.minute ?? 00),
    title: "Bedtime", body: "Your bedtime has arrived, go to sleep!"),
    (id: 2002, kind: NotificationKind.sleepBased, when: DateTime(now.year, now.month, now.day, info?.sleepEnd.hour ?? 08, info?.sleepEnd.minute ?? 00),
    title: "Wake-up!", body: "remember to log your sleep!"),
    ];
      for (final n in timed) {
    if (!n.when.isAfter(DateTime.now())) continue; // skip times already passed
    await scheduleReminder(
      id: n.id, kind: n.kind, when: n.when, title: n.title, body: n.body,
    );
  }
}

// this is where all of our time-based logs will live
