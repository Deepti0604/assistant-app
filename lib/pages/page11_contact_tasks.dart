import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nukleusassistantapp/services/task_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page11ContactTasks extends StatefulWidget {
  const Page11ContactTasks({
    super.key,
    required this.contactId,
    required this.contactName,
  });

  final String contactId;
  final String contactName;

  @override
  State<Page11ContactTasks> createState() => _Page11ContactTasksState();
}

class _Page11ContactTasksState extends State<Page11ContactTasks> {
  final _taskService = TaskService();

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _fmtTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final ampm = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $ampm';
  }

  Color _statusDot(String status) {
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

  // ---------------- POPUP 1: view + change status ----------------
  Future<void> _openTaskStatusPopup({
    required String taskId,
    required String title,
    required String currentStatus,
  }) async {
    String selected = currentStatus;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            return Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 14,
                bottom: MediaQuery.of(context).viewInsets.bottom + 14,
              ),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // header row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Status',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.mutedText,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selected,
                          dropdownColor: const Color(0xFF0B1020),
                          iconEnabledColor: Colors.white,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'ASSIGNED', child: Text('Assigned')),
                            DropdownMenuItem(value: 'IN_PROGRESS', child: Text('In Progress')),
                            DropdownMenuItem(value: 'COMPLETED', child: Text('Completed')),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setSheet(() => selected = v);
                          },
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    PremiumPrimaryButton(
                      label: 'Done',
                      icon: Icons.check_circle_outline,
                      onPressed: () async {
                        await _taskService.updateTaskStatus(
                          contactId: widget.contactId,
                          taskId: taskId,
                          newStatus: selected,
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------- POPUP 2: add task ----------------
  Future<void> _openAddTaskPopup() async {
    final titleCtrl = TextEditingController();
    String selectedStatus = 'ASSIGNED';
    bool saving = false;

    final parentContext = context;

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return StatefulBuilder(
          builder: (sheetContext, setSheet) {
            Future<void> save() async {
              final t = titleCtrl.text.trim();
              if (t.isEmpty) {
                ScaffoldMessenger.of(parentContext).showSnackBar(
                  const SnackBar(content: Text('Enter task title')),
                );
                return;
              }

              setSheet(() => saving = true);

              try {
                await _taskService.createTaskForContact(
                  contactId: widget.contactId,
                  contactName: widget.contactName,
                  title: t,
                  status: selectedStatus,
                );

                if (Navigator.of(sheetContext).canPop()) {
                  Navigator.of(sheetContext).pop();
                }
                return;
              } catch (e) {
                if (sheetContext.mounted) setSheet(() => saving = false);
                ScaffoldMessenger.of(parentContext).showSnackBar(
                  const SnackBar(content: Text('Failed to add task')),
                );
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 14,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 14,
              ),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Add Task',
                            style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                        IconButton(
                          onPressed: saving ? null : () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Task field
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: TextField(
                        controller: titleCtrl,
                        enabled: !saving,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.task_alt_outlined),
                          hintText: 'Enter Task',
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Status dropdown
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Status',
                        style: Theme.of(sheetContext).textTheme.labelLarge?.copyWith(
                              color: AppColors.mutedText,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedStatus,
                          dropdownColor: const Color(0xFF0B1020),
                          iconEnabledColor: Colors.white,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(value: 'ASSIGNED', child: Text('Assigned')),
                            DropdownMenuItem(value: 'IN_PROGRESS', child: Text('In Progress')),
                            DropdownMenuItem(value: 'COMPLETED', child: Text('Completed')),
                          ],
                          onChanged: saving
                              ? null
                              : (v) {
                                  if (v == null) return;
                                  setSheet(() => selectedStatus = v);
                                },
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    PremiumPrimaryButton(
                      label: saving ? 'Saving...' : 'Save Task',
                      icon: Icons.save_outlined,
                      onPressed: saving ? null : save,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    titleCtrl.dispose();
  }

  // ---------------- DELETE (matches your rules) ----------------
  // Your rules allow delete for:
  // 1) /users/{userId}/contacts/{contactId}/tasks/{taskId} (if auth.uid == userId)
  // 2) any collectionGroup('tasks') doc that has owner_id == auth.uid
  //
  // So we delete using the *exact* Firestore doc reference coming from the Stream.
  // This avoids "wrong path" issues completely.
  Future<void> _deleteTaskByRef(DocumentReference<Map<String, dynamic>> ref) async {
    await ref.delete();
  }

  Future<void> _confirmDeleteTask({
    required DocumentReference<Map<String, dynamic>> ref,
    required String title,
  }) async {
    final parentContext = context;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Are you sure?',
                        style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'This will permanently delete the task:\n"$title"',
                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: PremiumSecondaryButton(
                        label: 'Cancel',
                        icon: Icons.close,
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.delete_outline, color: Colors.white),
                        label: const Text(
                          'Delete',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53935), // 🔴 Red
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          try {
                            await _deleteTaskByRef(ref);

                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }

                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              const SnackBar(content: Text('Task deleted')),
                            );
                          } on FirebaseException catch (e) {
                            // If you ever see permission-denied here,
                            // make sure tasks have owner_id OR are under /users/{uid}/contacts/{...}/tasks
                            debugPrint('Delete failed: ${e.code} | ${e.message}');
                            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              SnackBar(content: Text('Delete failed: ${e.code}')),
                            );
                          } catch (e) {
                            debugPrint('Delete failed: $e');
                            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              const SnackBar(content: Text('Failed to delete task')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------- UI: Task list under each section ----------------
  Widget _section({
    required String status,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
  }) {
    final dot = _statusDot(status);
    final isCompletedSection = status == 'COMPLETED';

    return GlassCard(
      gradient: AppColors.headerGlowGradient,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // section title
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Text(
                _statusLabel(status),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (tasks.isEmpty)
            Text(
              'No tasks',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedText),
            )
          else
            Column(
              children: tasks.map((doc) {
                final d = doc.data();
                final title = (d['title'] ?? '').toString();
                final currentStatus = (d['status'] ?? 'ASSIGNED').toString();
                final isCompletedTask = currentStatus == 'COMPLETED';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),

                    // For completed tasks -> do not open status popup on tap
                    onTap: isCompletedTask
                        ? null
                        : () => _openTaskStatusPopup(
                              taskId: doc.id,
                              title: title,
                              currentStatus: currentStatus,
                            ),

                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),

                        // ✅ Completed category -> delete icon
                        if (isCompletedSection || isCompletedTask)
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: () => _confirmDeleteTask(
                              ref: doc.reference,
                              title: title,
                            ),
                            icon: const Icon(Icons.delete_outline, color: AppColors.mutedText),
                          )
                        else
                          const Icon(Icons.chevron_right, color: AppColors.mutedText),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return PremiumScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.lg),
        child: Column(
          children: [
            // top bar like screenshot
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  label: const Text(
                    '',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const Spacer(),
                _TopChip(text: _fmtDate(now)),
                const SizedBox(width: 10),
                _TopChip(text: _fmtTime(TimeOfDay.fromDateTime(now))),
              ],
            ),
            const SizedBox(height: 10),

            // contact title
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.contactName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ),
            const SizedBox(height: 12),

            // tasks content
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _taskService.streamTasksForContact(contactId: widget.contactId),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return const Center(
                      child: Text('Error loading tasks', style: TextStyle(color: Colors.white)),
                    );
                  }

                  final docs = snap.data?.docs ?? [];

                  final assigned = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  final inProgress = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  final completed = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

                  for (final doc in docs) {
                    final status = (doc.data()['status'] ?? 'ASSIGNED').toString();
                    if (status == 'IN_PROGRESS') {
                      inProgress.add(doc);
                    } else if (status == 'COMPLETED') {
                      completed.add(doc);
                    } else {
                      assigned.add(doc);
                    }
                  }

                  return SingleChildScrollView(
                    child: Column(
                      children: [
                        _section(status: 'ASSIGNED', tasks: assigned),
                        const SizedBox(height: 14),
                        _section(status: 'IN_PROGRESS', tasks: inProgress),
                        const SizedBox(height: 14),
                        _section(status: 'COMPLETED', tasks: completed),
                        const SizedBox(height: 22),

                        // bottom buttons like screenshot
                        Row(
                          children: [
                            Expanded(
                              child: PremiumSecondaryButton(
                                label: 'Edit',
                                icon: Icons.edit_outlined,
                                onPressed: _openAddTaskPopup,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: PremiumSecondaryButton(
                                label: 'Cancel',
                                icon: Icons.close,
                                onPressed: () => context.pop(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopChip extends StatelessWidget {
  const _TopChip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}