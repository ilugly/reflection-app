import 'package:flutter/services.dart';

import 'practice_plan.dart';

class PracticeReminders {
  const PracticeReminders();

  static const _channel = MethodChannel(
    'dev.local.reflection_app/practice_reminders',
  );

  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('permission') ?? false;

  Future<void> sync(PracticeReminder? reminder, DateTime now) {
    final upcoming = reminder != null && reminder.localTime.isAfter(now);
    return _channel.invokeMethod<void>(
      'sync',
      upcoming ? reminder.toJson() : null,
    );
  }
}
