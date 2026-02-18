import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:nukleusassistantapp/firebase_options.dart';
import 'package:nukleusassistantapp/models/reminder_model.dart';
import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/services/reminder_service.dart';

/// Handles local notifications (timezone-safe scheduling + action handling).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String remindersChannelId = 'reminders_channel';
  static const String remindersChannelName = 'Reminders';
  static const String remindersChannelDescription = 'Reminder alerts and follow-ups';

  static const String actionDone = 'DONE';
  static const String actionNotYet = 'NOT_YET';

  static const String _iosCategoryFollowUp = 'REMINDER_FOLLOW_UP';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      final dynamic tzResult = await FlutterTimezone.getLocalTimezone();
      final String localTimeZone = tzResult is String
          ? tzResult
          : (tzResult is Object && (tzResult as dynamic).name is String
              ? (tzResult as dynamic).name as String
              : tzResult.toString());
      tz.setLocalLocation(tz.getLocation(localTimeZone));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      final iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: [
          DarwinNotificationCategory(
            _iosCategoryFollowUp,
            actions: [
              DarwinNotificationAction.plain(actionDone, 'Done'),
              DarwinNotificationAction.plain(
                actionNotYet,
                'Not Yet',
                options: {DarwinNotificationActionOption.foreground},
              ),
            ],
          ),
        ],
      );

      final initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      await _createAndroidChannel();
      await requestPermissions();

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      final response = launchDetails?.notificationResponse;
      if (response != null) {
        unawaited(handleNotificationResponse(response));
      }

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService.init failed: $e');
      rethrow;
    }
  }

  Future<void> requestPermissions() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();

      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('NotificationService.requestPermissions failed: $e');
    }
  }

  Future<void> _createAndroidChannel() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    const channel = AndroidNotificationChannel(
      remindersChannelId,
      remindersChannelName,
      description: remindersChannelDescription,
      importance: Importance.high,
      playSound: true,
    );
    await android.createNotificationChannel(channel);
  }

  /// Returns the notification IDs that were actually scheduled.
  Future<Map<String, int>> scheduleReminderNotifications(ReminderModel reminder) async {
    await init();

    final now = DateTime.now();
    final preTime = reminder.scheduledAt.subtract(const Duration(minutes: 15));
    final postTime = reminder.scheduledAt.add(const Duration(minutes: 60));

    final baseId = _stableId(reminder.id);
    final preId = (baseId * 2) & 0x7fffffff;
    final postId = ((baseId * 2) + 1) & 0x7fffffff;

    final payload = jsonEncode({
      'reminderId': reminder.id,
      'title': reminder.title,
      'contactPerson': reminder.contactPerson,
      'contactId': reminder.contactId,
      'scheduledAt': reminder.scheduledAt.millisecondsSinceEpoch,
    });

    final ids = <String, int>{};

    if (preTime.isAfter(now)) {
      await _plugin.zonedSchedule(
        id: preId,
        title: 'Upcoming Reminder',
        body: '${reminder.title} at ${_formatTime(preTime)}',
        scheduledDate: tz.TZDateTime.from(preTime, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            remindersChannelId,
            remindersChannelName,
            channelDescription: remindersChannelDescription,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      ids['pre15'] = preId;
    }

    if (postTime.isAfter(now)) {
      await _plugin.zonedSchedule(
        id: postId,
        title: 'Reminder Follow-up',
        body: 'Did you complete "${reminder.title}"?',
        scheduledDate: tz.TZDateTime.from(postTime, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            remindersChannelId,
            remindersChannelName,
            channelDescription: remindersChannelDescription,
            importance: Importance.high,
            priority: Priority.high,
            actions: const <AndroidNotificationAction>[
              AndroidNotificationAction(actionDone, 'Done'),
              AndroidNotificationAction(actionNotYet, 'Not Yet', showsUserInterface: true),
            ],
          ),
          iOS: const DarwinNotificationDetails(categoryIdentifier: _iosCategoryFollowUp),
        ),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      ids['post60'] = postId;
    }

    return ids;
  }

  Future<void> cancelReminderNotifications(Map<String, dynamic> notificationIds) async {
    await init();
    try {
      for (final v in notificationIds.values) {
        final id = (v is int) ? v : int.tryParse(v.toString());
        if (id != null) await _plugin.cancel(id: id);
      }
    } catch (e) {
      debugPrint('NotificationService.cancelReminderNotifications failed: $e');
    }
  }

  static void _onDidReceiveNotificationResponse(NotificationResponse response) {
    unawaited(NotificationService.instance.handleNotificationResponse(response));
  }

  Future<void> handleNotificationResponse(NotificationResponse response) async {
    try {
      final payloadStr = response.payload;
      if (payloadStr == null || payloadStr.trim().isEmpty) return;

      final payload = _safeJsonDecode(payloadStr);
      if (payload == null) return;

      final reminderId = (payload['reminderId'] ?? '').toString();
      if (reminderId.isEmpty) return;

      final actionId = response.actionId;

      if (actionId == actionDone) {
        await _handleDone(reminderId);
        return;
      }

      if (actionId == actionNotYet) {
        await _handleNotYet(reminderId);
        return;
      }

      // Default tap: open edit as well (nice UX; not required, but safe).
      await _handleNotYet(reminderId);
    } catch (e) {
      debugPrint('NotificationService.handleNotificationResponse failed: $e');
    }
  }

  Future<void> _handleDone(String reminderId) async {
    final reminderService = ReminderService();
    final reminder = await reminderService.getReminderById(reminderId);
    if (reminder != null) {
      await cancelReminderNotifications(reminder.notificationIds);
    }
    await reminderService.deleteReminder(reminderId);
  }

  Future<void> _handleNotYet(String reminderId) async {
    final ctx = await _waitForContext();
    if (ctx == null) return;

    final reminderService = ReminderService();
    final reminder = await reminderService.getReminderById(reminderId);
    if (reminder == null) return;

    final reschedule = await showDialog<bool>(
      context: ctx,
      builder: (context) => AlertDialog(
        title: const Text('Reschedule?'),
        content: const Text('Reschedule this reminder?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    );

    if (reschedule != true) return;
    GoRouter.of(ctx).push(AppRoutes.page5CreateReminder, extra: reminder);
  }

  Future<BuildContext?> _waitForContext() async {
    for (var i = 0; i < 20; i++) {
      final ctx = AppRouter.rootNavigatorKey.currentContext;
      if (ctx != null) return ctx;
      await Future.delayed(const Duration(milliseconds: 150));
    }
    debugPrint('NotificationService: no context available for navigation/dialog.');
    return null;
  }

  static Map<String, dynamic>? _safeJsonDecode(String s) {
    try {
      final decoded = jsonDecode(s);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.map((k, v) => MapEntry(k.toString(), v));
      return null;
    } catch (e) {
      debugPrint('NotificationService: payload JSON decode failed: $e');
      return null;
    }
  }

  static String _formatTime(DateTime dt) {
    final hour = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }

  /// Stable (run-independent) 31-bit integer derived from a string.
  static int _stableId(String input) {
    const fnvPrime = 16777619;
    var hash = 2166136261;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * fnvPrime) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}

class UILocalNotificationDateInterpretation {
}

/// Background notification action handler (app terminated/background).
@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    debugPrint('notificationTapBackground Firebase init failed: $e');
  }

  await NotificationService.instance.handleNotificationResponse(response);
}
