import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../config/validators.dart';
import '../models/complaint.dart';
import '../state/qms_records_provider.dart';
import '../widgets/status_badge.dart';

class ComplaintsScreen extends StatefulWidget {
  const ComplaintsScreen({super.key});

  @override
  State<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends State<ComplaintsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<QmsRecordsProvider>().loadComplaints();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _CreateComplaintDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = context.select<QmsRecordsProvider, List<ComplaintRecord>>(
      (p) => p.complaints,
    );
    final isLoading = context.select<QmsRecordsProvider, bool>(
      (p) => p.isLoadingComplaints,
    );

    final q = _query.trim().toLowerCase();
    final items = q.isEmpty
        ? all
        : all.where((c) {
            return c.title.toLowerCase().contains(q) ||
                c.complaintNumber.toLowerCase().contains(q) ||
                (c.customerName?.toLowerCase().contains(q) ?? false) ||
                (c.serialNumber?.toLowerCase().contains(q) ?? false);
          }).toList();

    final showEmptyOrLoading = items.isEmpty;
    final itemCount = 1 + (showEmptyOrLoading ? 1 : items.length);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.indigoAccent,
        foregroundColor: Colors.white,
        onPressed: _openCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('New Complaint'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<QmsRecordsProvider>().loadComplaints(),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Field Complaints',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '${items.length} complaints',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'Search Field Complaints',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              );
            }

            if (showEmptyOrLoading) {
              if (isLoading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(
                        Icons.support_agent_outlined,
                        size: 40,
                        color: AppTheme.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No field complaints recorded.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              );
            }

            final item = items[index - 1];
            return Card(
              key: ValueKey('cmp-${item.id}'),
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          label: item.complaintNumber,
                          backgroundColor: const Color(0xFFEEF2FF),
                          foregroundColor: AppTheme.indigoDark,
                        ),
                        StatusBadge.priority(item.severity),
                        StatusBadge.taskStatus(item.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (item.customerName != null ||
                        item.deviceModel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (item.customerName != null) item.customerName!,
                          if (item.deviceModel != null) item.deviceModel!,
                          if (item.serialNumber != null)
                            'SN: ${item.serialNumber!}',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CreateComplaintDialog extends StatefulWidget {
  const _CreateComplaintDialog();

  @override
  State<_CreateComplaintDialog> createState() => _CreateComplaintDialogState();
}

class _CreateComplaintDialogState extends State<_CreateComplaintDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _customerController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialController = TextEditingController();
  final _descController = TextEditingController();
  String _severity = 'Medium';
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _customerController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await context.read<QmsRecordsProvider>().createComplaint({
        'title': _titleController.text.trim(),
        'customerName': _customerController.text.trim(),
        'deviceModel': _modelController.text.trim(),
        'serialNumber': _serialController.text.trim(),
        'severity': _severity,
        'description': _descController.text.trim(),
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Register Field Complaint'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Complaint Title *'),
                validator: (v) =>
                    FormValidators.requiredText(v, 'Complaint Title'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _customerController,
                decoration: const InputDecoration(labelText: 'Customer Name *'),
                validator: (v) =>
                    FormValidators.requiredText(v, 'Customer Name'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _modelController,
                decoration: const InputDecoration(labelText: 'Device Model'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _serialController,
                decoration: const InputDecoration(labelText: 'Serial Number'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _severity,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Severity'),
                items: const ['Low', 'Medium', 'High', 'Critical']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _severity = v);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
