import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page3Home extends StatelessWidget {
  const Page3Home({super.key});

  Future<void> _handleLogout(BuildContext context) async {
    try { 
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        context.go(AppRoutes.page1SignIn);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Logout failed. Please try again.'),
            backgroundColor: AppColors.errorRed,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      body: Stack(
        children: [
          Align(
            alignment: Alignment.center,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const HeaderGlowCard(
                    title: 'Welcome!',
                    subtitle: 'Manage your tasks efficiently.',
                    trailingIcon: Icons.notifications_none,
                  ),
                  const SizedBox(height: 18),
                  PremiumListRow(
                    icon: Icons.alarm,
                    title: 'Reminders',
                    subtitle: 'View and manage reminders',
                    onTap: () => context.push(AppRoutes.page4RemindersList),
                  ),
                  const SizedBox(height: 12),
                  PremiumListRow(
                    icon: Icons.calendar_month,
                    title: 'Create Meeting Records',
                    subtitle: 'Record the details of your all meetings',
                    onTap: () => context.push(AppRoutes.page8CreateMeeting),
                  ),
                  const SizedBox(height: 12),
                  PremiumListRow(
                    icon: Icons.folder_open,
                    title: 'View Meeting Records',
                    subtitle: 'Browse all your meeting records',
                    onTap: () => context.push(AppRoutes.page6ViewRecords),
                  ),
                  const SizedBox(height: 12),
                  PremiumListRow(
                    icon: Icons.assignment,
                    title: 'Tasks/Follow Ups',
                    subtitle: 'View and Assign the tasks',
                    onTap: () => context.push(AppRoutes.page10ViewTasks),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.only(top: AppSpacing.lg, right: AppSpacing.lg),
                child: _LogoutButton(onLogout: () => _handleLogout(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onLogout;

  const _LogoutButton({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.glass.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentBlue.withValues(alpha: 0.15),
            blurRadius: 12,
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onLogout,
          borderRadius: BorderRadius.circular(12),
          child: const Icon(
            Icons.logout_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}
