import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:nukleusassistantapp/models/meeting_record_model.dart';
import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/services/meeting_record_service.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page6ViewRecords extends StatefulWidget {
  const Page6ViewRecords({super.key});

  @override
  State<Page6ViewRecords> createState() => _Page6ViewRecordsState();
}

class _Page6ViewRecordsState extends State<Page6ViewRecords> {
  final _meetingService = MeetingRecordService();

  DateTime? _selectedDate;
  String? _selectedContact;
  List<String> _availableContacts = [];

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final contacts = await _meetingService.getContactPersons();
    if (mounted) {
      setState(() => _availableContacts = contacts);
    }
  }

  Future<void> _pickDateFilter() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 5)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) => Theme(data: Theme.of(context), child: child ?? const SizedBox.shrink()),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickContactFilter() async {
    if (_availableContacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts found')),
      );
      return;
    }

    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Contact'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _availableContacts.length,
            itemBuilder: (context, index) {
              final contact = _availableContacts[index];
              return ListTile(
                title: Text(contact),
                onTap: () => Navigator.pop(context, contact),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selected != null && mounted) {
      setState(() => _selectedContact = selected);
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedDate = null;
      _selectedContact = null;
    });
  }

  List<MeetingRecordModel> _applyFilters(List<MeetingRecordModel> records) {
    var filtered = records;

    // Filter by date (same calendar date)
    if (_selectedDate != null) {
      filtered = filtered.where((r) {
        return r.meetingDate.year == _selectedDate!.year &&
            r.meetingDate.month == _selectedDate!.month &&
            r.meetingDate.day == _selectedDate!.day;
      }).toList();
    }

    // Filter by contact person (exact match)
    if (_selectedContact != null) {
      filtered = filtered.where((r) => r.contactPerson == _selectedContact).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.page3Home); // ✅ change this route to your Page3 route
            }
          },
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HeaderGlowCard(
                  title: 'View Records',
                  subtitle: 'Access and view all your records.',
                  trailingIcon: Icons.receipt_long, // or Icons.list_alt / Icons.history
                ),
                const SizedBox(height: 16),
                Text('Filters:', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.start,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      onTap: _pickDateFilter,
                      child: PremiumChip(
                        label: _selectedDate == null ? 'Date' : DateFormat('dd/MM/yy').format(_selectedDate!),
                        icon: Icons.date_range,
                      ),
                    ),
                    InkWell(
                      onTap: _pickContactFilter,
                      child: PremiumChip(
                        label: _selectedContact ?? 'Contact Person',
                        icon: Icons.person_outline,
                      ),
                    ),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Date',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.mutedText, fontWeight: FontWeight.w800),
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Title',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.mutedText, fontWeight: FontWeight.w800),
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Contact Person',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.mutedText, fontWeight: FontWeight.w800),
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(color: AppColors.border.withValues(alpha: 0.7), height: 1),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.5,
                        child: StreamBuilder<List<MeetingRecordModel>>(
                          stream: _meetingService.watchMeetingRecords(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Error loading records',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
                                ),
                              );
                            }

                            final allRecords = snapshot.data ?? [];
                            final filteredRecords = _applyFilters(allRecords);

                            if (filteredRecords.isEmpty) {
                              return Center(
                                child: Text(
                                  'No records found',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.mutedText),
                                ),
                              );
                            }

                            return ListView.separated(
                              itemCount: filteredRecords.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final r = filteredRecords[index];
                                return InkWell(
                                  onTap: () => context.push(AppRoutes.page7MeetingDetail, extra: r.id),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.03),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            r.dateLabel,
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            r.title,
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            r.contactPerson,
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(Icons.chevron_right, color: AppColors.mutedText.withValues(alpha: 0.8), size: 18),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
