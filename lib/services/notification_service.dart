import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _fln =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    final InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _fln.initialize(settings);

    if (Platform.isAndroid) {
      final androidPlugin = _fln
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();

      // إنشاء قناة الإشعارات - هذا ضروري لعمل الإشعارات المجدولة
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'duas_reminders_channel',
        'Reminders',
        description: 'Channel for dua reminders',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      );

      await androidPlugin?.createNotificationChannel(channel);
    }

    _initialized = true;
  }

  Future<void> scheduleWeeklyReminders({
    required int id,
    required String title,
    required String body,
    required List<int> weekdays,
    required TimeOfDay time,
    String? payload,
  }) async {
    if (!_initialized) await initialize();

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    debugPrint('--- [NotificationService] Scheduling WEEKLY Reminder ---');
    debugPrint('      Current Time: $now');
    debugPrint(
      '      Input: weekdays=${weekdays.join(',')}, time=${time.hour}:${time.minute}, title=$title',
    );

    final androidDetails = const AndroidNotificationDetails(
      'duas_reminders_channel',
      'Reminders',
      channelDescription: 'Channel for dua reminders',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    for (final weekday in weekdays.toSet()) {
      final next = _nextInstanceOfWeekdayAndTime(weekday, time);
      debugPrint('      => Calculated instance for weekday $weekday: $next');
      await _fln.zonedSchedule(
        id + weekday, // Use weekday to create a unique ID
        title,
        body,
        next,
        details,
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: payload,
      );
    }
  }

  Future<void> scheduleDailyReminders({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    String? payload,
  }) async {
    if (!_initialized) await initialize();
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    debugPrint('--- [NotificationService] Scheduling DAILY Reminder ---');
    debugPrint('      Current Time: $now');
    debugPrint('      Input: time=${time.hour}:${time.minute}, title=$title');

    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'duas_reminders_channel',
        'Reminders',
        channelDescription: 'Channel for dua reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final next = _nextInstanceOfTime(time);
    debugPrint('      => Calculated next instance: $next');
    await _fln.zonedSchedule(
      id,
      title,
      body,
      next,
      details,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
  }

  Future<void> scheduleMonthlyReminders({
    required int id,
    required String title,
    required String body,
    required int dayOfMonth,
    required TimeOfDay time,
    String? payload,
  }) async {
    if (!_initialized) await initialize();
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    debugPrint('--- [NotificationService] Scheduling MONTHLY Reminder ---');
    debugPrint('      Current Time: $now');
    debugPrint(
      '      Input: dayOfMonth=$dayOfMonth, time=${time.hour}:${time.minute}, title=$title',
    );

    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'duas_reminders_channel',
        'Reminders',
        channelDescription: 'Channel for dua reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    for (int i = 0; i < 12; i++) {
      final next = _nextInstanceOfDayOfMonth(time, dayOfMonth, monthOffset: i);
      debugPrint('      => Calculated instance for month offset $i: $next');
      await _fln.zonedSchedule(
        id + i, // Unique ID for each month's notification
        title,
        body,
        next,
        details,
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    }
  }

  Future<void> scheduleOneTimeTomorrow({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    String? payload,
  }) async {
    if (!_initialized) await initialize();
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    debugPrint(
      '--- [NotificationService] Scheduling ONETIME Tomorrow Reminder ---',
    );
    debugPrint('      Current Time: $now');
    debugPrint('      Input: time=${time.hour}:${time.minute}, title=$title');

    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'duas_reminders_channel',
        'Reminders',
        channelDescription: 'Channel for dua reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    final tomorrow = _nextInstanceTomorrow(time);
    debugPrint('      => Calculated next instance: $tomorrow');
    await _fln.zonedSchedule(
      id,
      title,
      body,
      tomorrow,
      details,
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  Future<bool> requestExactAlarmPermission() async {
    if (Platform.isAndroid) {
      final androidPlugin = _fln
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final bool? hasPermission = await androidPlugin
          ?.canScheduleExactNotifications();
      if (hasPermission == false) {
        await androidPlugin?.requestExactAlarmsPermission();
        return false;
      }
    }
    return true;
  }

  tz.TZDateTime _nextInstanceOfWeekdayAndTime(int weekday, TimeOfDay time) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    // If the scheduled date is in the past, move it to the next day to start searching
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // Find the next occurrence of the desired weekday
    while (scheduledDate.weekday != weekday) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  tz.TZDateTime _nextInstanceTomorrow(TimeOfDay time) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    return tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      time.hour,
      time.minute,
    );
  }

  tz.TZDateTime _nextInstanceOfDayOfMonth(
    TimeOfDay time,
    int dayOfMonth, {
    int monthOffset = 0,
  }) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    int year = now.year;
    int month = now.month + monthOffset;
    if (month > 12) {
      year += (month - 1) ~/ 12;
      month = (month - 1) % 12 + 1;
    }

    final int lastDay = DateTime(year, month + 1, 0).day;
    final int day = dayOfMonth > lastDay ? lastDay : dayOfMonth;

    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      year,
      month,
      day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      return _nextInstanceOfDayOfMonth(
        time,
        dayOfMonth,
        monthOffset: monthOffset + 1,
      );
    }
    return scheduledDate;
  }

  Future<void> cancel(int id) async {
    if (!_initialized) await initialize();
    await _fln.cancel(id);
  }

  Future<void> cancelBatch(List<int> ids) async {
    if (!_initialized) await initialize();
    for (final id in ids) {
      await _fln.cancel(id);
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) await initialize();
    await _fln.cancelAll();
  }

  // Cancel all notifications for a specific dua ID
  Future<void> cancelDuaNotifications(int duaId) async {
    if (!_initialized) await initialize();
    
    // Cancel all possible notification IDs for this dua
    final baseId = duaId * 10;
    for (int i = 0; i < 15; i++) {
      await _fln.cancel(baseId + i);
    }
  }

  /// Schedules a weekly reminder for Surah Al-Kahf every Friday at 7 AM.
  Future<void> scheduleSurahAlKahfReminder() async {
    if (!_initialized) await initialize();

    const int friday = 5; // DateTime.friday is 5
    const TimeOfDay reminderTime = TimeOfDay(hour: 7, minute: 0);
    const int notificationId = 1001; // A unique ID for this specific notification

    await scheduleWeeklyReminders(
      id: notificationId,
      title: 'تذكير يوم الجمعة',
      body: 'لا تنسى قراءة سورة الكهف، فإنها نور ما بين الجمعتين.',
      weekdays: [friday],
      time: reminderTime,
      payload: 'surah_al_kahf_reminder',
    );

    debugPrint('--- [NotificationService] Surah Al-Kahf reminder scheduled successfully for every Friday at 7 AM ---');
  }

  /// Schedules Friday reminder (customizable for settings)
  Future<void> scheduleFridayReminder() async {
    if (!_initialized) await initialize();

    const int friday = 5; // DateTime.friday is 5
    const TimeOfDay reminderTime = TimeOfDay(hour: 7, minute: 0);
    const int notificationId = 1002; // A unique ID for Friday reminders from settings

    await scheduleWeeklyReminders(
      id: notificationId,
      title: 'تذكير يوم الجمعة',
      body: 'لا تنسى قراءة سورة الكهف، فإنها نور ما بين الجمعتين.',
      weekdays: [friday],
      time: reminderTime,
      payload: 'friday_reminder',
    );

    debugPrint('--- [NotificationService] Friday reminder scheduled successfully ---');
  }

  /// Cancels Friday reminder
  Future<void> cancelFridayReminder() async {
    if (!_initialized) await initialize();
    
    const int notificationId = 1002; // Same ID used in scheduleFridayReminder
    const int friday = 5;
    
    // Cancel the Friday notification (ID + weekday)
    await _fln.cancel(notificationId + friday);
    
    debugPrint('--- [NotificationService] Friday reminder cancelled successfully ---');
  }
}
