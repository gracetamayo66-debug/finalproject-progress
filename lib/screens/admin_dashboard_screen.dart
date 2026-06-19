import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import 'issue_detail_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  Map<String, int> _issueCounts(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> issues,
  ) {
    var pending = 0;
    var inProgress = 0;
    var resolved = 0;

    for (final issue in issues) {
      final status = (issue.data()['status'] ?? 'Pending').toString();
      switch (status.toLowerCase()) {
        case 'resolved':
          resolved++;
          break;
        case 'in progress':
          inProgress++;
          break;
        default:
          pending++;
      }
    }

    return {
      'Total': issues.length,
      'Pending': pending,
      'In progress': inProgress,
      'Resolved': resolved,
    };
  }

  Future<void> _signOut(BuildContext context) async {
    Navigator.of(context).popUntil((route) => route.isFirst);
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirestoreService().getIssues(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load reports. ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final issues = snapshot.data!.docs;
          final counts = _issueCounts(issues);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status management',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            user?.email ?? 'Admin account',
                            style: TextStyle(
                              color: colors.onPrimary.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      color: colors.onPrimary,
                      size: 38,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: counts.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisExtent: 92,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, index) {
                  final entry = counts.entries.elementAt(index);
                  return Container(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          entry.key,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entry.value.toString(),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Reports',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (issues.isEmpty)
                Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  padding: const EdgeInsets.all(24),
                  child: const Center(child: Text('No reports yet')),
                ),
              for (final issue in issues) _AdminIssueRow(issue: issue),
            ],
          );
        },
      ),
    );
  }
}

class _AdminIssueRow extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> issue;

  const _AdminIssueRow({required this.issue});

  @override
  State<_AdminIssueRow> createState() => _AdminIssueRowState();
}

class _AdminIssueRowState extends State<_AdminIssueRow> {
  static const _statuses = ['Pending', 'In Progress', 'Resolved'];

  bool _isUpdating = false;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return const Color(0xFF15803D);
      case 'in progress':
        return const Color(0xFF0369A1);
      default:
        return const Color(0xFFB45309);
    }
  }

  String _submittedAt(Map<String, dynamic> data) {
    final timestamp = data['timestamp'];
    if (timestamp is! Timestamp) return 'Recently submitted';

    final date = timestamp.toDate();
    return '${date.month}/${date.day}/${date.year}';
  }

  Future<void> _updateStatus(String status) async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);
    try {
      await FirestoreService().updateStatus(widget.issue.id, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status updated to $status.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status could not be updated.')),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _deleteIssue() async {
    if (_isUpdating) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove report?'),
        content: const Text(
          'This will permanently remove this invalid or duplicate report.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isUpdating = true);
    try {
      await FirestoreService().deleteIssue(widget.issue.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report removed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report could not be removed.')),
      );
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.issue.data();
    final colors = Theme.of(context).colorScheme;
    final status = (data['status'] ?? 'Pending').toString();
    final selectedStatus = _statuses.contains(status) ? status : 'Pending';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                IssueDetailScreen(issueId: widget.issue.id),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              (data['title'] ?? 'Untitled issue').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                (data['category'] ?? 'General').toString(),
                                (data['location'] ?? '').toString(),
                                _submittedAt(data),
                              ].where((item) => item.isNotEmpty).join(' - '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: _statusColor(status).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: _statusColor(status),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'Update status',
                      prefixIcon: Icon(Icons.manage_history_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: _statuses
                        .map(
                          (statusOption) => DropdownMenuItem(
                            value: statusOption,
                            child: Text(statusOption),
                          ),
                        )
                        .toList(),
                    onChanged: _isUpdating
                        ? null
                        : (value) {
                            if (value != null && value != status) {
                              _updateStatus(value);
                            }
                          },
                  ),
                ),
                if (_isUpdating) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: _isUpdating ? null : _deleteIssue,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove invalid/duplicate'),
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
