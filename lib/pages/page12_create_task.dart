import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nukleusassistantapp/services/task_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Page12CreateTask extends StatefulWidget {
  const Page12CreateTask({
    super.key,
    required this.contactId,
    this.contactName,
    this.contactEmail,
  });

  final String contactId;
  final String? contactEmail;
  final String? contactName; // optional (nice to show in header)

  @override
  State<Page12CreateTask> createState() => _Page12CreateTaskState();
}

class _Page12CreateTaskState extends State<Page12CreateTask> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _taskService = TaskService();

  bool _isSaving = false;

  DateTime? _dueDate;
  TimeOfDay? _dueTime;

  String _status = 'ASSIGNED';

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ASSIGNED':
        return const Color(0xFFFFD54A); // yellow
      case 'IN_PROGRESS':
        return const Color(0xFF4AA3FF); // blue
      case 'COMPLETED':
        return const Color(0xFF4DDB7C); // green
      default:
        return AppColors.accentBlue;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ASSIGNED':
        return 'Assigned';
      case 'IN_PROGRESS':
        return 'In Progress';
      case 'COMPLETED':
        return 'Completed';
      default:
        return status;
    }
  }

  DateTime? _composeDueAt() {
    if (_dueDate == null) return null;
    final t = _dueTime ?? const TimeOfDay(hour: 9, minute: 0);
    return DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day, t.hour, t.minute);
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) => Theme(data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) setState(() => _dueDate = picked);
  }

  Future<void> _pickDueTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) setState(() => _dueTime = picked);
  }

  Future<void> _openEmailDraft({
    required String to,
    required String contactName,
    required String taskTitle,
    required String userName,
  }) async {
    final subject = 'Task Assigned: $taskTitle';

    final body = '''
  Hi $contactName,
  You have been assigned a task "$taskTitle" by "$userName".
  Please reach out "$userName" for further clearifications!
  Thanks & Regards ,
  "$userName"
  ''';

    final uri = Uri(
      scheme: 'mailto',
      path: to,
      queryParameters: {
        'subject': subject,
        'body': body,
      },
    );

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open email app')),
      );
    }
  }

  Widget _statusPill(String status) {
    final selected = _status == status;
    final c = _statusColor(status);

    return GestureDetector(
      onTap: _isSaving ? null : () => setState(() => _status = status),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? c.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: selected ? c.withValues(alpha: 0.95) : AppColors.border.withValues(alpha: 0.75),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(
              _statusLabel(status),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? Colors.white : AppColors.mutedText,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      ),
    );
  }

Future<void> _saveTask() async {
  debugPrint('SAVE TASK: started');

  final title = _titleController.text.trim();
  if (title.isEmpty) {
    debugPrint('SAVE TASK: title empty');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please enter task title')),
    );
    return;
  }

  setState(() => _isSaving = true);

  try {
    debugPrint('SAVE TASK: calling Firestore createTaskForContact');

    final taskId = await _taskService.createTaskForContact(
      contactId: widget.contactId,
      contactName: (widget.contactName ?? 'Unknown'),
      title: title,
      status: _status,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      dueAt: _composeDueAt(),
    );

    debugPrint('SAVE TASK: created taskId=$taskId');

    final toEmail = (widget.contactEmail ?? '').trim();
    debugPrint('SAVE TASK: contactEmail=$toEmail');

    final user = FirebaseAuth.instance.currentUser;
    final userName = (user?.displayName ?? user?.email ?? 'User').trim();

    if (toEmail.isNotEmpty) {
      debugPrint('SAVE TASK: launching mailto');
      await _openEmailDraft(
        to: toEmail,
        contactName: (widget.contactName ?? 'there').trim(),
        taskTitle: title,
        userName: userName,
      );
    } else {
      debugPrint('SAVE TASK: email missing, skipping mailto');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task created, but contact has no email')),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Task added for contact')),
    );

    context.pop(true);
  } catch (e) {
    debugPrint('SAVE TASK: ERROR = $e');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed: $e')),
    );
  } finally {
    if (mounted) setState(() => _isSaving = false);
    debugPrint('SAVE TASK: finished');
  }
}

  @override
  Widget build(BuildContext context) {
    final contactTitle = widget.contactName?.trim().isNotEmpty == true
        ? widget.contactName!.trim()
        : 'Contact';

    return PremiumScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: _isSaving ? null : () => context.pop(false),
        ),
        // title: Text(
        //   'Create Task',
        //   style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
        // ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HeaderGlowCard(
              title: 'Add Task for $contactTitle',
              subtitle: 'Assign and track follow-ups for this contact person.',
              trailingIcon: Icons.person_pin_circle_outlined,
            ),
            const SizedBox(height: AppSpacing.lg),

            const PremiumSectionTitle('Task Title'),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _titleController,
                enabled: !_isSaving,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.task_alt_outlined),
                  hintText: 'Enter task title',
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            const PremiumSectionTitle('Status'),
            const SizedBox(height: 10),
            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _statusPill('ASSIGNED'),
                  _statusPill('IN_PROGRESS'),
                  _statusPill('COMPLETED'),
                ],
              ),
            ),

            // const SizedBox(height: AppSpacing.lg),
            // const PremiumSectionTitle('Due Date & Time (Optional)'),
            // const SizedBox(height: 10),
            // GlassCard(
            //   child: Column(
            //     children: [
            //       ListTile(
            //         leading: const Icon(Icons.calendar_month_outlined, color: Colors.white),
            //         title: Text(
            //           _dueDate == null
            //               ? 'Select due date'
            //               : '${_dueDate!.day.toString().padLeft(2, '0')}-${_dueDate!.month.toString().padLeft(2, '0')}-${_dueDate!.year}',
            //           style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            //         ),
            //         trailing: const Icon(Icons.chevron_right, color: AppColors.mutedText),
            //         onTap: _isSaving ? null : _pickDueDate,
            //       ),
            //       Divider(color: AppColors.border.withValues(alpha: 0.55), height: 1),
            //       ListTile(
            //         leading: const Icon(Icons.schedule_outlined, color: Colors.white),
            //         title: Text(
            //           _dueTime == null ? 'Select due time' : _dueTime!.format(context),
            //           style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            //         ),
            //         trailing: const Icon(Icons.chevron_right, color: AppColors.mutedText),
            //         onTap: _isSaving ? null : _pickDueTime,
            //       ),
            //     ],
            //   ),
            // ),

            // const SizedBox(height: AppSpacing.lg),
            // const PremiumSectionTitle('Notes (Optional)'),
            // const SizedBox(height: 10),
            // GlassCard(
            //   padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            //   child: TextField(
            //     controller: _notesController,
            //     enabled: !_isSaving,
            //     minLines: 4,
            //     maxLines: 7,
            //     style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
            //     decoration: const InputDecoration(
            //       prefixIcon: Icon(Icons.notes_outlined),
            //       hintText: 'Add notes / details (optional)',
            //     ),
            //   ),
            // ),

            const SizedBox(height: AppSpacing.xl),
            PremiumPrimaryButton(
              label: _isSaving ? 'Saving...' : 'Create Task',
              icon: Icons.check_circle_outline,
              onPressed: _isSaving ? null : _saveTask,
            ),
            const SizedBox(height: 12),
            PremiumSecondaryButton(
              label: 'Cancel',
              icon: Icons.close,
              onPressed: _isSaving ? null : () => context.pop(false),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}