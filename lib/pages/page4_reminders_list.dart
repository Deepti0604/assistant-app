import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nukleusassistantapp/models/reminder_model.dart';
import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/services/reminder_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page4RemindersList extends StatefulWidget {
  const Page4RemindersList({super.key});

  @override
  State<Page4RemindersList> createState() => _Page4RemindersListState();
}

class _Page4RemindersListState extends State<Page4RemindersList> {
  final _reminderService = ReminderService();

  // ✅ Filters
  DateTime? _selectedDate; // filter by day
  String? _selectedContact; // filter by contact person

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  // ✅ Chip labels like your screenshot (09/02/26, CEO sir)
  String _formatChipDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final yy = two(d.year % 100);
    return '${two(d.day)}/${two(d.month)}/$yy'; // dd/MM/yy
  }

  String _chipLabelDate() =>
      _selectedDate == null ? 'Date' : _formatChipDate(_selectedDate!);

  String _chipLabelContact() =>
      _selectedContact == null ? 'Contact Person' : _selectedContact!;

  void _clearFilters() {
    setState(() {
      _selectedDate = null;
      _selectedContact = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.accentBlue,
                  surface: Colors.black,
                  onSurface: Colors.white,
                ),
            dialogBackgroundColor: Colors.black,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickContact(List<String> contacts) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Contact Person',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                ...contacts.map(
                  (c) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      c,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.white),
                    ),
                    onTap: () => Navigator.pop(context, c),
                  ),
                ),
                const SizedBox(height: 6),
                PremiumPrimaryButton(
                  label: 'Close',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (value != null) setState(() => _selectedContact = value);
  }

  // ✅ FILTER CHIP (this was missing)
  Widget _filterChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withOpacity(0.10)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white70),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // ----------- Date format for popup -----------
  String _formatPopupDateTime(DateTime dt) {
    const monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];

    final day = dt.day.toString().padLeft(2, '0');
    final month = monthNames[dt.month - 1];
    final year = dt.year;

    final hour = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);

    return '$day $month $year, $displayHour:$minute $period';
  }

  // ----------- Modal action pill -----------
  Widget _modalPill({
    required String label,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),

            // 🔵 Primary (Edit) button
            gradient: isPrimary
                ? const LinearGradient(
                    colors: [
                      Color(0xFF2F6FED),
                      Color(0xFF1E4FCB),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,

            // ❌ Cancel button background = transparent
            color: isPrimary ? null : Colors.transparent,

            // ✨ Border
            border: isPrimary
                ? null
                : Border.all(
                    color: Colors.white.withOpacity(0.6),
                    width: 1,
                  ),

            // 🌟 Subtle white glow
            // boxShadow: isPrimary
            //     ? [
            //         BoxShadow(
            //           color: const Color(0xFF2F6FED).withOpacity(0.5),
            //           blurRadius: 18,
            //           spreadRadius: 1,
            //           offset: const Offset(0, 6),
            //         ),
            //       ]
            //     : [
            //         BoxShadow(
            //           color: Colors.white.withOpacity(0.15),
            //           blurRadius: 12,
            //           spreadRadius: 0.5,
            //           offset: const Offset(0, 4),
            //         ),
            //       ],
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete() async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0B0F17),
        title: const Text(
          'Delete Reminder?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This action cannot be undone.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> _openReminderPopup(ReminderModel reminder) async {
    final formattedDate = _formatPopupDateTime(reminder.scheduledAt);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ Title + delete icon
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reminder.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    InkWell(
                      onTap: () async {
                        final ok = await _confirmDelete();
                        if (!ok) return;

                        if (ctx.mounted) Navigator.pop(ctx);

                        try {
                          await _reminderService.deleteReminder(reminder.id);
                        } catch (_) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Failed to delete reminder. Try again.'),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.delete_outline,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Text(
                  'Contact: ${reminder.contactPerson}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.mutedText),
                ),
                const SizedBox(height: 4),
                Text(
                  'Scheduled: $formattedDate',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.mutedText),
                ),

                const SizedBox(height: 18),

                Row(
                  children: [
                    _modalPill(
                      label: 'Edit',
                      isPrimary: true,
                      onTap: () async {
                        Navigator.pop(ctx);

                        final updated = await context.push<bool>(
                          AppRoutes.page5CreateReminder,
                          extra: reminder,
                        );

                        if (updated == true && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Reminder updated')),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 12),
                    _modalPill(
                      label: 'Cancel',
                      onTap: () => Navigator.pop(ctx),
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

  @override
  Widget build(BuildContext context) {
    final hasFilters = _selectedDate != null || _selectedContact != null;

    return PremiumScaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go(AppRoutes.page3Home),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      // ✅ Only "+" FAB remains
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accentBlue,
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.page5CreateReminder),
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          children: [
            const HeaderGlowCard(
              title: 'Reminders',
              subtitle: 'Manage your tasks efficiently.',
              trailingIcon: Icons.notifications_none,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<ReminderModel>>(
                stream: _reminderService.watchReminders(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentBlue,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading reminders',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppColors.mutedText),
                      ),
                    );
                  }

                  final remindersRaw = snapshot.data ?? [];

                  final contacts = remindersRaw
                      .map((r) => r.contactPerson.trim())
                      .where((v) => v.isNotEmpty)
                      .toSet()
                      .toList()
                    ..sort();

                  final reminders = remindersRaw.where((r) {
                    final passDate = _selectedDate == null
                        ? true
                        : _dateOnly(r.scheduledAt) == _dateOnly(_selectedDate!);

                    final passContact = _selectedContact == null
                        ? true
                        : r.contactPerson.trim() == _selectedContact;

                    return passDate && passContact;
                  }).toList();

                  return Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            'Filters:',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: Colors.white70),
                          ),
                          const SizedBox(width: 10),
                          _filterChip(
                            icon: Icons.calendar_month_outlined,
                            label: _chipLabelDate(),
                            onTap: _pickDate,
                          ),
                          const SizedBox(width: 10),
                          _filterChip(
                            icon: Icons.person_outline,
                            label: _chipLabelContact(),
                            onTap: contacts.isEmpty
                                ? () {}
                                : () => _pickContact(contacts),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: hasFilters ? _clearFilters : null,
                            child: Text(
                              'Clear All',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: hasFilters
                                        ? AppColors.accentBlue
                                        : Colors.white38,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: remindersRaw.isEmpty
                            ? Center(
                                child: Text(
                                  'No reminders yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: AppColors.mutedText),
                                ),
                              )
                            : reminders.isEmpty
                                ? Center(
                                    child: Text(
                                      'No reminders found',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: AppColors.mutedText),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: reminders.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final reminder = reminders[index];
                                      return PremiumListRow(
                                        icon: Icons.check_circle_outline,
                                        title: reminder.title,
                                        subtitle: reminder.whenLabel,
                                        onTap: () => _openReminderPopup(reminder),
                                      );
                                    },
                                  ),
                      ),
                    ],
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