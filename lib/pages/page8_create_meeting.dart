import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';

import 'package:nukleusassistantapp/models/contact_model.dart';
import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/services/ai_service.dart';
import 'package:nukleusassistantapp/services/contact_service.dart';
import 'package:nukleusassistantapp/services/meeting_record_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page8CreateMeeting extends StatefulWidget {
  const Page8CreateMeeting({super.key});

  @override
  State<Page8CreateMeeting> createState() => _Page8CreateMeetingState();
}

class _Page8CreateMeetingState extends State<Page8CreateMeeting> {
  final _titleController = TextEditingController();
  final _participantsController = TextEditingController();
  final _descriptionController = TextEditingController();

  final _aiService = AiService();
  final _meetingService = MeetingRecordService();
  final _contactService = ContactService();

  DateTime? _date;
  TimeOfDay? _time;
  bool _isLoading = false;

  String? _selectedContactId;
  String? _selectedContactName;
  List<ContactModel> _contacts = [];
  bool _loadingContacts = false;
  late final StreamSubscription<List<ContactModel>> _contactsSub;

  @override
  void initState() {
    super.initState();
    _loadContacts();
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
    _contactsSub.cancel();
    _titleController.dispose();
    _participantsController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) => Theme(
          data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
          data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _showContactPicker() async {
    // ALWAYS show contact picker modal, even when empty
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
                            subtitle:
                                contact.email != null || contact.phone != null
                                    ? Text(
                                        contact.email ?? contact.phone ?? '',
                                        style: const TextStyle(
                                            color: AppColors.mutedText,
                                            fontSize: 12),
                                      )
                                    : null,
                            trailing: isSelected
                                ? const Icon(Icons.check_circle,
                                    color: AppColors.accentBlue)
                                : null,
                            onTap: () => Navigator.pop(context, contact),
                          );
                        } else {
                          // Add new contact option
                          return Column(
                            children: [
                              Divider(
                                  color:
                                      AppColors.border.withValues(alpha: 0.5),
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
      // Navigate to create contact page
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

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _createMeeting() async {
    // Validate required fields
    if (_titleController.text.trim().isEmpty ||
        _selectedContactName == null ||
        _selectedContactName!.isEmpty ||
        _date == null ||
        _time == null) {
      _showError('Please fill all required fields');
      return;
    }

    if (_descriptionController.text.trim().isEmpty) {
      _showError('Description is required');
      return;
    }

    final meetingAtLocal = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );

    // if (meetingAtLocal.isBefore(DateTime.now())) {
    //   _showError('Meeting time must be in the future');
    //   return;
    // }

    setState(() => _isLoading = true);

    // default empty values
    List<String> keyPoints = [];
    List<String> decisions = [];
    List<String> actionItems = [];
    DateTime? followUpAt;

    try {
      // Call Gemini for AI summary
      final summary = await _aiService.generateMeetingSummary(
        title: _titleController.text.trim(),
        contactPerson: _selectedContactName!,
        meetingAt: meetingAtLocal,
        descriptionRaw: _descriptionController.text.trim(),
        participants: _participantsController.text.trim(),
      );

      keyPoints = List<String>.from(summary['keyPoints'] ?? []);
      decisions = List<String>.from(summary['decisions'] ?? []);
      actionItems = List<String>.from(summary['actionItems'] ?? []);
      followUpAt = summary['followUpAt'] as DateTime?;
    } catch (e) {
      debugPrint('AI summary failed: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('AI summary failed. Try again.');
      return; // STOP - do not clear form
    }

    try {
      // Save meeting record
      await _meetingService.createMeetingRecord(
        title: _titleController.text.trim(),
        contactPerson: _selectedContactName!,
        contactId: _selectedContactId,
        meetingDate: meetingAtLocal,
        participants: _participantsController.text.trim(),
        descriptionRaw: _descriptionController.text.trim(),
        keyPoints: keyPoints,
        decisions: decisions,
        followUp: [],
        actionItems: actionItems,
        followUpAt: followUpAt,
      );

      if (!mounted) return;
      context.pushReplacement(AppRoutes.page6ViewRecords);
    } catch (e) {
      debugPrint('Error saving meeting record: $e');
      if (!mounted) return;
      _showError('Failed to save meeting. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            const HeaderGlowCard(
              title: 'Create Meeting',
              subtitle: 'Schedule a new meeting.',
              trailingIcon: Icons.calendar_month,
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _titleController,
                enabled: !_isLoading,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.white),
                decoration: const InputDecoration(
                    border: InputBorder.none, hintText: 'Title'),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              child: InkWell(
                onTap: _isLoading ? null : _showContactPicker,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline,
                          color: AppColors.mutedText),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedContactName ?? 'Contact Person',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: _selectedContactName == null
                                        ? Theme.of(context).hintColor
                                        : Colors.white,
                                  ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: _isLoading
                            ? AppColors.mutedText.withValues(alpha: 0.5)
                            : AppColors.mutedText,
                      ),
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
                onTap: _isLoading ? null : _pickDate),
            const SizedBox(height: 12),
            PremiumListRow(
                icon: Icons.access_time,
                title: 'Time',
                subtitle: timeLabel,
                onTap: _isLoading ? null : _pickTime),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _participantsController,
                enabled: !_isLoading,

                // ✅ opens number pad
                keyboardType: TextInputType.number,

                // ✅ allows digits only
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],

                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.white),

                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.group_outlined),
                  hintText: 'Participants (optional)',
                ),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _descriptionController,
                enabled: !_isLoading,
                minLines: 4,
                maxLines: 10,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.white, height: 1.55),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.notes_outlined),
                    hintText: 'Description'),
              ),
            ),
            const SizedBox(height: 18),
            PremiumPrimaryButton(
              label: _isLoading ? 'Processing...' : 'Set Meeting',
              onPressed: _isLoading ? null : _createMeeting,
            ),
          ],
        ),
      ),
    );
  }
}
