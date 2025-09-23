import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dart:io';
import '../models/task_model.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    try {
      print('Initializing notification service...');

      // Skip notifications on Windows desktop and web due to plugin limitations
      if (Platform.isWindows || kIsWeb) {
        print('Skipping notifications on Windows/web platform');
        _isInitialized = false;
        return;
      }

      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
            requestSoundPermission: true,
            requestBadgePermission: true,
            requestAlertPermission: true,
          );

      const InitializationSettings initializationSettings =
          InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsIOS,
          );

      await _notifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      _isInitialized = true;
      print('Notification service initialized: $_isInitialized');
    } catch (e) {
      print('Error initializing notifications: $e');
      _isInitialized = false;
    }
  }

  static void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    print('Notification tapped: ${response.payload}');
  }

  static Future<void> scheduleTaskNotification(TaskModel task) async {
    // Check if notifications are supported and initialized
    if (!_isInitialized) {
      print(
        'Notifications not initialized or not supported, skipping notification for task: ${task.task}',
      );
      return;
    }

    try {
      await _notifications.zonedSchedule(
        task.id ?? 0,
        'Task Reminder: ${task.task}',
        task.details,
        tz.TZDateTime.from(task.scheduledTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_channel',
            'Task Notifications',
            channelDescription: 'Notifications for scheduled tasks',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default.wav',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      print('Notification scheduled for task: ${task.task}');
    } catch (e) {
      print('Error scheduling notification for task ${task.task}: $e');
    }
  }

  static Future<void> cancelNotification(int id) async {
    if (!_isInitialized) return;
    try {
      await _notifications.cancel(id);
    } catch (e) {
      print('Error canceling notification $id: $e');
    }
  }

  static Future<void> cancelAllNotifications() async {
    if (!_isInitialized) return;
    try {
      await _notifications.cancelAll();
    } catch (e) {
      print('Error canceling all notifications: $e');
    }
  }

  static Future<void> scheduleMultipleNotifications(
    List<TaskModel> tasks,
  ) async {
    if (!_isInitialized) {
      print(
        'Notifications not initialized or not supported, skipping multiple notifications',
      );
      return;
    }

    for (final task in tasks) {
      if (task.id != null && task.scheduledTime.isAfter(DateTime.now())) {
        await scheduleTaskNotification(task);
      }
    }
  }

  static Future<List<PendingNotificationRequest>>
  getPendingNotifications() async {
    if (!_isInitialized) return [];
    try {
      return await _notifications.pendingNotificationRequests();
    } catch (e) {
      print('Error getting pending notifications: $e');
      return [];
    }
  }
}
