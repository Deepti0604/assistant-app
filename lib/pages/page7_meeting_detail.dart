import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:nukleusassistantapp/models/meeting_record_model.dart';
import 'package:nukleusassistantapp/services/ai_service.dart';
import 'package:nukleusassistantapp/services/meeting_record_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page7MeetingDetail extends StatefulWidget {
  const Page7MeetingDetail({super.key, required this.meetingId});
  final String meetingId;

  @override
  State<Page7MeetingDetail> createState() => _Page7MeetingDetailState();
}

class _Page7MeetingDetailState extends State<Page7MeetingDetail> {
  final _meetingService = MeetingRecordService();
  final _aiService = AiService();

  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  MeetingRecordModel? _meeting;
  MeetingRecordModel? _originalMeeting;

  late final TextEditingController _titleController;
  late final TextEditingController _contactController;
  late final TextEditingController _participantsController;
  late final TextEditingController _descriptionController;

  DateTime? _editedDate;
  TimeOfDay? _editedTime;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _contactController = TextEditingController();
    _participantsController = TextEditingController();
    _descriptionController = TextEditingController();
    _loadMeeting();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contactController.dispose();
    _participantsController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadMeeting() async {
    try {
      final meeting =
          await _meetingService.getMeetingRecordById(widget.meetingId);
      if (!mounted) return;

      if (meeting == null) {
        _showError('Meeting not found');
        context.pop();
        return;
      }

      setState(() {
        _meeting = meeting;
        _originalMeeting = meeting;
        _isLoading = false;
      });

      _titleController.text = meeting.title;
      _contactController.text = meeting.contactPerson;
      _participantsController.text = meeting.participants ?? '';
      _descriptionController.text = meeting.descriptionRaw;
      _editedDate = meeting.meetingDate;
      _editedTime = TimeOfDay.fromDateTime(meeting.meetingDate);
    } catch (e) {
      debugPrint('Error loading meeting: $e');
      if (!mounted) return;
      _showError('Failed to load meeting');
      context.pop();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _editedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) => Theme(
          data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) {
      setState(() => _editedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _editedTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
          data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) {
      setState(() => _editedTime = picked);
    }
  }

  Future<void> _saveMeeting() async {
    if (_meeting == null) return;

    setState(() => _isSaving = true);

    try {
      final meetingAtLocal = DateTime(
        _editedDate!.year,
        _editedDate!.month,
        _editedDate!.day,
        _editedTime!.hour,
        _editedTime!.minute,
      );

      await _meetingService.updateMeetingRecord(
        recordId: widget.meetingId,
        title: _titleController.text.trim(),
        contactPerson: _contactController.text.trim(),
        meetingDate: meetingAtLocal,
        participants: _participantsController.text.trim(),
        descriptionRaw: _descriptionController.text.trim(),
      );

      // Reload to get updated data
      await _loadMeeting();

      if (!mounted) return;
      setState(() => _isEditing = false);
    } catch (e) {
      debugPrint('Error saving meeting: $e');
      if (!mounted) return;
      _showError('Failed to save changes');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _regenerateSummary() async {
    if (_meeting == null) return;

    // Validate description
    if (_descriptionController.text.trim().isEmpty) {
      _showError('Description cannot be empty');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final meetingAtLocal = DateTime(
        _editedDate!.year,
        _editedDate!.month,
        _editedDate!.day,
        _editedTime!.hour,
        _editedTime!.minute,
      );

      // Call Gemini to regenerate summary
      final summary = await _aiService.generateMeetingSummary(
        title: _titleController.text.trim(),
        contactPerson: _contactController.text.trim(),
        meetingAt: meetingAtLocal,
        descriptionRaw: _descriptionController.text.trim(),
        participants: _participantsController.text.trim(),
      );

      // Safely convert from Gemini response
      final keyPoints = List<String>.from(summary['keyPoints'] ?? []);
      final decisions = List<String>.from(summary['decisions'] ?? []);
      final actionItems = List<String>.from(summary['actionItems'] ?? []);
      final followUpAt = summary['followUpAt'] as DateTime?;

      // Update Firestore with new arrays AND descriptionRaw
      await _meetingService.updateMeetingRecord(
        recordId: widget.meetingId,
        descriptionRaw: _descriptionController.text.trim(),
        keyPoints: keyPoints,
        decisions: decisions,
        actionItems: actionItems,
        followUpAt: followUpAt,
        clearFollowUpAt: followUpAt == null,
      );

      // Reload to get updated data
      await _loadMeeting();

      if (!mounted) return;
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Summary regenerated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error regenerating summary: $e');
      if (!mounted) return;
      _showError('AI summary failed. Try again.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _cancelEdit() {
    if (_originalMeeting == null) return;

    setState(() {
      _isEditing = false;
      _titleController.text = _originalMeeting!.title;
      _contactController.text = _originalMeeting!.contactPerson;
      _participantsController.text = _originalMeeting!.participants ?? '';
      _descriptionController.text = _originalMeeting!.descriptionRaw;
      _editedDate = _originalMeeting!.meetingDate;
      _editedTime = TimeOfDay.fromDateTime(_originalMeeting!.meetingDate);
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const PremiumScaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_meeting == null) {
      return const PremiumScaffold(
        body: Center(child: Text('Meeting not found')),
      );
    }

    final dateLabel =
        _editedDate == null ? '' : DateFormat('dd/MM/yy').format(_editedDate!);

    return PremiumScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
            const SizedBox(height: 8),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isEditing) ...[
                    // Date and Time pickers in edit mode
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _pickDate,
                            child: PremiumChip(
                              label: dateLabel,
                              icon: Icons.date_range,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: _pickTime,
                            child: PremiumChip(
                              label: _editedTime?.format(context) ?? '',
                              icon: Icons.access_time,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _contactController,
                      enabled: !_isSaving,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Contact Person',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ] else ...[
                    // Read-only chips
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        PremiumChip(
                            label: _meeting!.dateLabel, icon: Icons.date_range),
                        PremiumChip(
                            label: DateFormat('hh:mm a')
                                .format(_meeting!.meetingDate),
                            icon: Icons.access_time),
                        PremiumChip(
                            label: _meeting!.contactPerson,
                            icon: Icons.person_outline),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (_isEditing)
                    TextField(
                      controller: _titleController,
                      enabled: !_isSaving,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w800),
                      decoration: const InputDecoration(
                        labelText: 'Meeting Title',
                        border: OutlineInputBorder(),
                      ),
                    )
                  else
                    Text(
                      _meeting!.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  if (_isEditing) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _participantsController,
                      enabled: !_isSaving,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Participants (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descriptionController,
                      enabled: !_isSaving,
                      minLines: 3,
                      maxLines: 8,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Colors.white, height: 1.55),
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  _DescriptionSection(
                    descriptionRaw: _meeting!.descriptionRaw,
                    isEditing: _isEditing,
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Key Points / Highlights',
                    items: _meeting!.keyPoints,
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Decisions / Conclusions',
                    items: _meeting!.decisions,
                  ),
                  const SizedBox(height: 14),
                  _DetailSection(
                    title: 'Next Follow-up Actions',
                    items: _meeting!.actionItems,
                  ),
                  const SizedBox(height: 14),
                  _FollowUpSection(followUpAt: _meeting!.followUpAt),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (!_isEditing)
              Row(
                children: [
                  Expanded(
                    child: PremiumSecondaryButton(
                      label: 'Edit',
                      onPressed: () => setState(() => _isEditing = true),
                      icon: Icons.edit,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PremiumPrimaryButton(
                      label: 'Close',
                      onPressed: () => context.pop(),
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: PremiumSecondaryButton(
                          label: 'Cancel',
                          onPressed: _isSaving ? null : _cancelEdit,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PremiumPrimaryButton(
                          label: _isSaving ? 'Saving...' : 'Save',
                          onPressed: _isSaving ? null : _saveMeeting,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PremiumPrimaryButton(
                    label: _isSaving ? 'Regenerating...' : 'Regenerate Summary',
                    onPressed: _isSaving ? null : _regenerateSummary,
                    icon: Icons.auto_awesome,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DescriptionSection extends StatelessWidget {
  const _DescriptionSection(
      {required this.descriptionRaw, required this.isEditing});

  final String descriptionRaw;
  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    if (!isEditing) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Description',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (descriptionRaw.isEmpty)
          const Text(
            '—',
            style: TextStyle(color: AppColors.mutedText, fontSize: 14),
          )
        else
          Text(
            descriptionRaw,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.white, height: 1.55),
          ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Text(
            'No items',
            style: TextStyle(color: AppColors.mutedText, fontSize: 14),
          )
        else
          Column(
            children: [
              for (final t in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: AppColors.accentBlue,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.white, height: 1.55),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _FollowUpSection extends StatelessWidget {
  const _FollowUpSection({required this.followUpAt});

  final DateTime? followUpAt;

  @override
  Widget build(BuildContext context) {
    if (followUpAt == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Follow-up',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (followUpAt == null)
          const Text(
            'No follow-up scheduled',
            style: TextStyle(color: AppColors.mutedText, fontSize: 14),
          )
        else
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: AppColors.accentBlue),
              const SizedBox(width: 8),
              Text(
                DateFormat('dd/MM/yyyy - hh:mm a').format(followUpAt!),
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.white),
              ),
            ],
          ),
      ],
    );
  }
}
