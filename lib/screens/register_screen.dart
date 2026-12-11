import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/role.dart';
import '../models/task.dart';
import '../state/task_provider.dart';
import '../widgets/status_badge.dart';
import 'iir_screen.dart';

enum RegisterType {
  iir(
    title: 'IIR Register',
    subtitle: 'Inward Inspection Register',
  ),
  fir(
    title: 'FIR Register',
    subtitle: 'Final Inspection Register',
  ),
  vir(
    title: 'VIR Register',
    subtitle: 'Vendor-line Inspection Register',
  ),
  dispatch(
    title: 'Dispatch Register',
    subtitle: 'Completed & Dispatch-ready records',
  ),
  dir(
    title: 'DIR',
    subtitle: 'Device & Deviation Inspection Register',
  );

  const RegisterType({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.type});

  final RegisterType type;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<InspectionTask> _filterTasks(List<InspectionTask> all) {
    final q = _query.trim().toLowerCase();
    return all.where((t) {
      final matchesRegister = switch (widget.type) {
        RegisterType.iir => t.category == RolePermissions.catIir,
        RegisterType.fir => t.category == RolePermissions.catFir,
        RegisterType.vir => t.category == RolePermissions.catVir,
        RegisterType.dispatch =>
          t.status == 'Complete' ||
              t.subCategory == 'Final Visual Inspection' ||
              t.iirReport?.disposition == 'Accepted',
        RegisterType.dir =>
          t.isDeviceInspection ||
              t.iirReport != null ||
              (t.iirReport?.rejectedQty ?? 0) > 0,
      };
      if (!matchesRegister) return false;
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.taskCode.toLowerCase().contains(q) ||
          t.reference.toLowerCase().contains(q) ||
          (t.serialNumber?.toLowerCase().contains(q) ?? false) ||
          (t.vendorName?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final allTasks =
        context.select<TaskProvider, List<InspectionTask>>((t) => t.tasks);
    final isLoading = context.select<TaskProvider, bool>((t) => t.isLoading);
    final records = _filterTasks(allTasks);

    final showEmptyOrLoading = records.isEmpty;
    final itemCount = 1 + (showEmptyOrLoading ? 1 : records.length);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () => context.read<TaskProvider>().loadTasks(),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.type.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '${widget.type.subtitle} · ${records.length} records',
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search ${widget.type.title}',
                      prefixIcon: const Icon(Icons.search),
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
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.folder_open_outlined,
                        size: 40,
                        color: AppTheme.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No records in ${widget.type.title}.',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              );
            }

            final task = records[index - 1];
            return Card(
              key: ValueKey('${widget.type.name}-${task.id}'),
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => IirScreen(task: task)),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (task.reference.isNotEmpty)
                            StatusBadge(
                              label: task.reference,
                              backgroundColor: const Color(0xFFECFEFF),
                              foregroundColor: AppTheme.tealDark,
                            ),
                          StatusBadge.taskStatus(task.status),
                          StatusBadge.priority(task.priority),
                          if (task.iirReport != null)
                            StatusBadge(
                              label: task.iirReport!.disposition,
                              backgroundColor: const Color(0xFFDCFCE7),
                              foregroundColor: AppTheme.greenSuccess,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        task.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      if (task.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.subtitle,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${task.taskCode} · ${task.assignedToName ?? 'Unassigned'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: AppTheme.indigoAccent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
