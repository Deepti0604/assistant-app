import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nukleusassistantapp/models/contact_model.dart';
import 'package:nukleusassistantapp/models/reminder_model.dart';
import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/services/contact_service.dart';
import 'package:nukleusassistantapp/services/reminder_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page5CreateReminder extends StatefulWidget {
  const Page5CreateReminder({
    super.key,
    this.editReminder,
  });

  /// If not null => page works in Edit mode
  final ReminderModel? editReminder;

  @override
  State<Page5CreateReminder> createState() => _Page5CreateReminderState();
}

class _Page5CreateReminderState extends State<Page5CreateReminder> {
  final _titleController = TextEditingController();
  final _reminderService = ReminderService();
  final _contactService = ContactService();

  DateTime? _date;
  TimeOfDay? _time;
  bool _isSaving = false;

  String? _selectedContactId;
  String? _selectedContactName;
  List<ContactModel> _contacts = [];
  bool _loadingContacts = false;
  StreamSubscription<List<ContactModel>>? _contactsSub;

  bool get _isEditMode => widget.editReminder != null;

  @override
  void initState() {
    super.initState();
    _loadContacts();
    _prefillIfEdit();
  }

  void _prefillIfEdit() {
    final r = widget.editReminder;
    if (r == null) return;

    _titleController.text = r.title;
    _selectedContactId = r.contactId;
    _selectedContactName = r.contactPerson;

    _date = DateTime(r.scheduledAt.year, r.scheduledAt.month, r.scheduledAt.day);
    _time = TimeOfDay(hour: r.scheduledAt.hour, minute: r.scheduledAt.minute);
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);

    _contactsSub = _contactService.streamContacts().listen(
      (contacts) {
        if (!mounted) return;
        setState(() {
          _contacts = contacts;
          _loadingContacts = false;
        });
      },
      onError: (e) {
        debugPrint('streamContacts error: $e');
        if (!mounted) return;
        setState(() {
          _contacts = [];
          _loadingContacts = false;
        });
      },
    );

    // Safety unlock so UI never stays stuck
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      if (_loadingContacts) setState(() => _loadingContacts = false);
    });
  }

  @override
  void dispose() {
    _contactsSub?.cancel();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) =>
          Theme(data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
      builder: (context, child) =>
          Theme(data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _showContactPicker() async {
    final result = await showModalBottomSheet<dynamic>(
      context: context,
      backgroundColor: const Color(0xFF1A1A1D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Contact',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: Colors.white),
              ),
            ),
            Divider(color: AppColors.border.withValues(alpha: 0.5), height: 1),
            Flexible(
              child: _contacts.isEmpty
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Text(
                            'No contacts yet',
                            style: TextStyle(
                                color: AppColors.mutedText, fontSize: 14),
                          ),
                        ),
                        Divider(
                            color: AppColors.border.withValues(alpha: 0.5),
                            height: 1),
                        ListTile(
                          leading: const Icon(Icons.add_circle_outline,
                              color: AppColors.accentBlue),
                          title: const Text(
                            '+ New Contact Person',
                            style: TextStyle(
                                color: AppColors.accentBlue,
                                fontWeight: FontWeight.w600),
                          ),
                          onTap: () => Navigator.pop(context, 'CREATE_NEW'),
                        ),
                      ],
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: _contacts.length + 1,
                      itemBuilder: (context, index) {
                        if (index < _contacts.length) {
                          final contact = _contacts[index];
                          final isSelected = _selectedContactId == contact.id;
                          return ListTile(
                            leading: Icon(
                              Icons.person_outline,
                              color: isSelected
                                  ? AppColors.accentBlue
                                  : AppColors.mutedText,
                            ),
                            title: Text(
                              contact.name,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.accentBlue
                                    : Colors.white,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            subtitle: contact.email != null || contact.phone != null
                                ? Text(
                                    contact.email ?? contact.phone ?? '',
                                    style: const TextStyle(
                                        color: AppColors.mutedText, fontSize: 12),
                                  )
                                : null,
                            trailing: isSelected
                                ? const Icon(Icons.check_circle,
                                    color: AppColors.accentBlue)
                                : null,
                            onTap: () => Navigator.pop(context, contact),
                          );
                        } else {
                          return Column(
                            children: [
                              Divider(
                                  color: AppColors.border.withValues(alpha: 0.5),
                                  height: 1),
                              ListTile(
                                leading: const Icon(Icons.add_circle_outline,
                                    color: AppColors.accentBlue),
                                title: const Text(
                                  '+ New Contact Person',
                                  style: TextStyle(
                                      color: AppColors.accentBlue,
                                      fontWeight: FontWeight.w600),
                                ),
                                onTap: () =>
                                    Navigator.pop(context, 'CREATE_NEW'),
                              ),
                            ],
                          );
                        }
                      },
                    ),
            ),
          ],
        ),
      ),
    );

    if (result == 'CREATE_NEW') {
      final newContact =
          await context.push<ContactModel>(AppRoutes.page9CreateContact);
      if (newContact != null && mounted) {
        setState(() {
          _selectedContactId = newContact.id;
          _selectedContactName = newContact.name;
        });
      }
    } else if (result is ContactModel && mounted) {
      setState(() {
        _selectedContactId = result.id;
        _selectedContactName = result.name;
      });
    }
  }

  DateTime _combineDateTime(DateTime d, TimeOfDay t) =>
      DateTime(d.year, d.month, d.day, t.hour, t.minute);

  Future<void> _handleSave() async {
    final title = _titleController.text.trim();

    // Validation
    if (title.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a title')),
        );
      }
      return;
    }

    if (_selectedContactName == null || _selectedContactName!.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a contact person')),
        );
      }
      return;
    }

    if (_date == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a date')),
        );
      }
      return;
    }

    if (_time == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a time')),
        );
      }
      return;
    }

    final scheduledAt = _combineDateTime(_date!, _time!);

    // For create: future only; for edit: allow past? (keeping your old rule)
    if (!_isEditMode && scheduledAt.isBefore(DateTime.now())) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reminder time must be in the future')),
        );
      }
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (_isEditMode) {
        // ✅ UPDATE
        await _reminderService.updateReminder(
          reminderId: widget.editReminder!.id,
          title: title,
          contactPerson: _selectedContactName,
          scheduledAt: scheduledAt,
        );

        if (mounted) context.pop(true); // return updated=true
      } else {
        // ✅ CREATE
        await _reminderService.createReminder(
          title: title,
          contactPerson: _selectedContactName!,
          contactId: _selectedContactId,
          scheduledAt: scheduledAt,
        );

        if (mounted) context.pop();
      }
    } catch (e) {
      debugPrint('Error saving reminder: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Failed to update reminder. Please try again.'
                : 'Failed to save reminder. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Accept edit reminder passed via GoRouter extra
    final extra = GoRouterState.of(context).extra;
    final editReminder = (widget.editReminder ??
        (extra is ReminderModel ? extra : null));

    // If extra exists and widget.editReminder is null, prefill once
    if (editReminder != null && widget.editReminder == null) {
      // prevent repeated prefill rebuild loops
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // if already filled, skip
        if (_titleController.text.trim().isNotEmpty) return;
        setState(() {
          _titleController.text = editReminder.title;
          _selectedContactId = editReminder.contactId;
          _selectedContactName = editReminder.contactPerson;
          _date = DateTime(editReminder.scheduledAt.year,
              editReminder.scheduledAt.month, editReminder.scheduledAt.day);
          _time = TimeOfDay(
              hour: editReminder.scheduledAt.hour,
              minute: editReminder.scheduledAt.minute);
        });
      });
    }

    final isEdit = editReminder != null;

    final dateLabel = _date == null
        ? 'Select date'
        : '${_date!.day.toString().padLeft(2, '0')}/${_date!.month.toString().padLeft(2, '0')}/${_date!.year.toString().substring(2)}';

    final timeLabel = _time == null ? 'Select time' : _time!.format(context);

    return PremiumScaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HeaderGlowCard(
              title: isEdit ? 'Edit Reminder' : 'Create Reminder',
              subtitle: isEdit
                  ? 'Update your reminder details.'
                  : 'Set a reminder in seconds.',
            ),
            const SizedBox(height: 16),

            // Title
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _titleController,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.white),
                decoration:
                    const InputDecoration(border: InputBorder.none, hintText: 'Title'),
              ),
            ),

            const SizedBox(height: 12),

            // Contact picker
            GlassCard(
              child: InkWell(
                onTap: _showContactPicker,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline, color: AppColors.mutedText),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedContactName ?? 'Contact Person',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: _selectedContactName == null
                                    ? Theme.of(context).hintColor
                                    : Colors.white,
                              ),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, color: AppColors.mutedText),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            PremiumListRow(
              icon: Icons.date_range,
              title: 'Date',
              subtitle: dateLabel,
              onTap: _pickDate,
            ),

            const SizedBox(height: 12),

            PremiumListRow(
              icon: Icons.access_time,
              title: 'Time',
              subtitle: timeLabel,
              onTap: _pickTime,
            ),

            const SizedBox(height: 18),

            PremiumPrimaryButton(
              label: _isSaving
                  ? (isEdit ? 'Updating...' : 'Saving...')
                  : (isEdit ? 'Update Reminder' : 'Set Reminder'),
              onPressed: _isSaving ? null : _handleSave,
            ),

            if (_loadingContacts) ...[
              const SizedBox(height: 12),
              const Center(
                child: CircularProgressIndicator(color: AppColors.accentBlue),
              ),
            ],
          ],
        ),
      ),
    );
  }
}