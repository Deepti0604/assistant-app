import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nukleusassistantapp/nav.dart';
import 'package:nukleusassistantapp/theme.dart';
import 'package:nukleusassistantapp/ui/premium_widgets.dart';

class Page10ViewTasks extends StatefulWidget {
  const Page10ViewTasks({super.key});

  @override
  State<Page10ViewTasks> createState() => _Page10ViewTasksState();
}

class _Page10ViewTasksState extends State<Page10ViewTasks> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String? _filterContactId;
  String? _filterContactName;
  String? _filterContactEmail;

  bool get _hasFilters => _filterContactId != null;

  // ---------- Helpers ----------
  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// ✅ Contact picker with Add Contact (+) support
  /// Returns true if user selected a contact.
  Future<bool> _pickContact() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> loadDocs() async {
      final snap = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('contacts')
          .orderBy('name')
          .get();
      return snap.docs;
    }

    final docs = await loadDocs();
    if (!mounted) return false;
    // final email = (doc.data()['email'] ?? '').toString();

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        return GlassCard(
          padding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.78,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row + Add contact
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select Contact Person',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
                      onPressed: () {
                        Navigator.pop(context, {'action': '__ADD__'});
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: ListView.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: AppColors.border.withValues(alpha: 0.45),
                    ),
                    itemBuilder: (context, i) {
                      final doc = docs[i];
                      final data = doc.data();

                      final name = (data['name'] ?? '').toString();
                      final email = (data['email'] ?? '').toString(); // ✅ email fetched here

                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.person_outline, color: Colors.white),
                        title: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right, color: AppColors.mutedText),
                        onTap: () {
                          Navigator.pop(context, {
                            'contactId': doc.id,
                            'contactName': name,
                            'contactEmail': email, // ✅ pass back
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return false;
    if (result == null) return false;

    // ✅ Add new contact flow
    if (result['action'] == '__ADD__') {
      await context.push(AppRoutes.page9CreateContact);
      if (!mounted) return false;
      return await _pickContact(); // reopen after creating
    }

    // ✅ Selected contact
    final pickedId = (result['contactId'] ?? '').toString();
    final pickedName = (result['contactName'] ?? '').toString();
    final pickedEmail = (result['contactEmail'] ?? '').toString();

    if (pickedId.isEmpty) return false;

    setState(() {
      _filterContactId = pickedId;
      _filterContactName = pickedName;
      _filterContactEmail = pickedEmail.isEmpty ? null : pickedEmail;
    });

    return true;
  }

  void _clearAll() {
    setState(() {
      _filterContactId = null;
      _filterContactName = null;
      _filterContactEmail = null; // ✅ add
    });
  }

  /// ✅ Tasks list query (collectionGroup) ordered by updated_at
  Query<Map<String, dynamic>> _taskQuery() {
    final user = _auth.currentUser;
    if (user == null) {
      // safe fallback, doesn't crash
      return _firestore.collection('users').limit(0);
    }

    Query<Map<String, dynamic>> q = _firestore
        .collectionGroup('tasks')
        .where('owner_id', isEqualTo: user.uid);

    if (_filterContactId != null) {
      q = q.where('contact_id', isEqualTo: _filterContactId);
    }

    // ✅ only ONE orderBy
    return q.orderBy('updated_at', descending: true);
  }

  Future<void> _openCreateTask() async {
    // If no contact chosen, open picker first
    if (_filterContactId == null) {
      final ok = await _pickContact();
      if (!ok) return;
    }

    // Now open Page 12
    context.push(
      AppRoutes.page12CreateTask,
      extra: {
        'contactId': _filterContactId!,
        'contactName': _filterContactName,
        'contactEmail': _filterContactEmail,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return PremiumScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        // title: Text(
        //   'View Tasks',
        //   style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
        // ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateTask,
        backgroundColor: AppColors.accentBlue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HeaderGlowCard(
              title: 'View Tasks',
              subtitle: 'View & set tasks',
              trailingIcon: Icons.playlist_add_check,
            ),
            const SizedBox(height: AppSpacing.lg),

            // Filters row
            Row(
              children: [
                Text(
                  'Filters:',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterChipButton(
                    icon: Icons.person_outline,
                    label: _filterContactName?.isNotEmpty == true
                        ? _filterContactName!
                        : 'Contact Person',
                    onTap: _pickContact,
                    active: _filterContactId != null,
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _hasFilters ? _clearAll : null,
                  child: Text(
                    'Clear All',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: _hasFilters ? AppColors.accentBlue : AppColors.mutedText,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Table header
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: const [
                  Expanded(flex: 2, child: _TableHeader('Date')),
                  Expanded(flex: 3, child: _TableHeader('Contact Person')),
                  SizedBox(width: 24),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: user == null
                  ? const Center(
                      child: Text('Not logged in', style: TextStyle(color: Colors.white)),
                    )
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _taskQuery().snapshots(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (snap.hasError) {
                          return Center(
                            child: Text(
                              'Error loading tasks:\n${snap.error}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          );
                        }

                        final docs = snap.data?.docs ?? [];

                        // ✅ Group into one "record" per contact per day (updated_at day)
                        final Map<String, _TaskGroupRow> groups = {};

                        for (final doc in docs) {
                          final d = doc.data();

                          final contactId = (d['contact_id'] ?? '').toString();
                          final contactName = (d['contact_name'] ?? '—').toString();

                          DateTime? dt;
                          final updated = d['updated_at'];
                          final created = d['created_at'];
                          if (updated is Timestamp) dt = updated.toDate();
                          if (dt == null && created is Timestamp) dt = created.toDate();
                          if (dt == null) continue;

                          final dayKey =
                              '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                          final key = '$contactId|$dayKey';

                          final existing = groups[key];
                          if (existing == null) {
                            groups[key] = _TaskGroupRow(
                              contactId: contactId,
                              contactName: contactName,
                              recordDate: DateTime(dt.year, dt.month, dt.day),
                              lastUpdatedAt: dt,
                            );
                          } else if (dt.isAfter(existing.lastUpdatedAt)) {
                            groups[key] = existing.copyWith(lastUpdatedAt: dt);
                          }
                        }

                        final rows = groups.values.toList()
                          ..sort((a, b) => b.lastUpdatedAt.compareTo(a.lastUpdatedAt));

                        if (rows.isEmpty) {
                          return _EmptyState(onAdd: _openCreateTask);
                        }

                        return ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final r = rows[i];
                            final dateText = _fmtDate(r.recordDate);

                            return GlassCard(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              child: InkWell(
                                onTap: () {
                                  context.push(
                                    AppRoutes.page11ContactTasks,
                                    extra: {
                                      'contactId': r.contactId,
                                      'contactName': r.contactName,
                                    },
                                  );
                                },
                                child: Row(
                                  children: [
                                    Expanded(flex: 2, child: _TableCell(dateText)),
                                    Expanded(flex: 3, child: _TableCell(r.contactName)),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.chevron_right, color: AppColors.mutedText),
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
    );
  }
}

// ---------- Small UI widgets ----------
class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.active,
  });

  final IconData icon;
  final String label;
  final Future<bool> Function() onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: InkWell(
        onTap: () => onTap(),
        child: Row(
          children: [
            Icon(
              icon,
              color: active ? AppColors.accentBlue : AppColors.mutedText,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.mutedText,
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _TableCell extends StatelessWidget {
  const _TableCell(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _TaskGroupRow {
  final String contactId;
  final String contactName;
  final DateTime recordDate; // day only
  final DateTime lastUpdatedAt; // for sorting

  const _TaskGroupRow({
    required this.contactId,
    required this.contactName,
    required this.recordDate,
    required this.lastUpdatedAt,
  });

  _TaskGroupRow copyWith({DateTime? lastUpdatedAt}) => _TaskGroupRow(
        contactId: contactId,
        contactName: contactName,
        recordDate: recordDate,
        lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.playlist_add_check, color: Colors.white, size: 30),
            const SizedBox(height: 10),
            Text(
              'No tasks found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Use + to create your first task.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedText,
                  ),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: 'Create Task',
              icon: Icons.add,
              onPressed: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}