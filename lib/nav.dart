import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nukleusassistantapp/models/reminder_model.dart';

import 'package:nukleusassistantapp/pages/page1_sign_in.dart';
import 'package:nukleusassistantapp/pages/page2_create_account.dart';
import 'package:nukleusassistantapp/pages/page3_home.dart';
import 'package:nukleusassistantapp/pages/page4_reminders_list.dart';
import 'package:nukleusassistantapp/pages/page5_create_reminder.dart';
import 'package:nukleusassistantapp/pages/page6_view_records.dart';
import 'package:nukleusassistantapp/pages/page7_meeting_detail.dart';
import 'package:nukleusassistantapp/pages/page8_create_meeting.dart';
import 'package:nukleusassistantapp/pages/page9_create_contact.dart';
import 'package:nukleusassistantapp/pages/page10_view_tasks.dart';
import 'package:nukleusassistantapp/pages/page11_contact_tasks.dart';
import 'package:nukleusassistantapp/pages/page12_create_task.dart';

/// GoRouter configuration for app navigation
///
/// This uses go_router for declarative routing, which provides:
/// - Type-safe navigation
/// - Deep linking support (web URLs, app links)
/// - Easy route parameters
/// - Navigation guards and redirects
///
/// To add a new route:
/// 1. Add a route constant to AppRoutes below
/// 2. Add a GoRoute to the routes list
/// 3. Navigate using context.go() or context.push()
/// 4. Use context.pop() to go back.
class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.page1SignIn,
    routes: [
      GoRoute(
        path: AppRoutes.page1SignIn,
        name: 'page1SignIn',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page1SignIn()),
      ),
      GoRoute(
        path: AppRoutes.page2CreateAccount,
        name: 'page2CreateAccount',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page2CreateAccount()),
      ),
      GoRoute(
        path: AppRoutes.page3Home,
        name: 'page3Home',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page3Home()),
      ),
      GoRoute(
        path: AppRoutes.page4RemindersList,
        name: 'page4RemindersList',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page4RemindersList()),
      ),
      GoRoute(
        path: AppRoutes.page5CreateReminder,
        builder: (context, state) {
          final edit = state.extra is ReminderModel ? state.extra as ReminderModel : null;
          return Page5CreateReminder(editReminder: edit);
        },
      ),
      GoRoute(
        path: AppRoutes.page6ViewRecords,
        name: 'page6ViewRecords',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page6ViewRecords()),
      ),
      GoRoute(
        path: AppRoutes.page7MeetingDetail,
        name: 'page7MeetingDetail',
        pageBuilder: (context, state) {
          final meetingId = state.extra;
          if (meetingId is! String) {
            return const NoTransitionPage(child: Page6ViewRecords());
          }
          return NoTransitionPage(child: Page7MeetingDetail(meetingId: meetingId));
        },
      ),
      GoRoute(
        path: AppRoutes.page8CreateMeeting,
        name: 'page8CreateMeeting',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page8CreateMeeting()),
      ),
      GoRoute(
        path: AppRoutes.page9CreateContact,
        name: 'page9CreateContact',
        pageBuilder: (context, state) => const NoTransitionPage(child: Page9CreateContact()),
      ),
      GoRoute(
        path: AppRoutes.page10ViewTasks,
        name: 'page10ViewTasks',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: Page10ViewTasks()),
      ),
      GoRoute(
        path: AppRoutes.page11ContactTasks,
        pageBuilder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return NoTransitionPage(
            child: Page11ContactTasks(
              contactId: data['contactId'] as String,
              contactName: (data['contactName'] ?? '').toString(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.page12CreateTask,
        name: 'page12CreateTask',
        pageBuilder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return NoTransitionPage(
            child: Page12CreateTask(
              contactId: data['contactId'] as String,
              contactName: data['contactName'] as String?,
              contactEmail: (data['contactEmail'] ?? '').toString(),
            ),
          );
        },
      ),
    ],
  );
}

/// Route path constants
/// Use these instead of hard-coding route strings
class AppRoutes {
  static const String page1SignIn = '/';
  static const String page2CreateAccount = '/create-account';
  static const String page3Home = '/home';
  static const String page4RemindersList = '/reminders';
  static const String page5CreateReminder = '/reminders/new';
  static const String page6ViewRecords = '/records';
  static const String page7MeetingDetail = '/records/detail';
  static const String page8CreateMeeting = '/meeting/new';
  static const String page9CreateContact = '/contacts/new';
  static const String page10ViewTasks = '/tasks';
  static const String page11ContactTasks = '/contacts/tasks';             
  static const String page12CreateTask = '/contacts/tasks/new';
}
