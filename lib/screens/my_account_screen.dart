import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/task.dart';
import '../models/user.dart';
import '../state/auth_provider.dart';
import '../state/task_provider.dart';
import '../widgets/motion_widgets.dart';
import '../widgets/password_settings_dialog.dart';
import '../widgets/status_badge.dart';

/// My Account screen inspired by References #11 and #12.
class MyAccountScreen extends StatelessWidget {
  const MyAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, AppUser?>((a) => a.currentUser);
    final tasks =
        context.select<TaskProvider, List<InspectionTask>>((t) => t.tasks);
    if (user == null) return const SizedBox.shrink();

    final completedCount = tasks.where((t) => t.status == 'Complete').length;
    final pendingCount = tasks.where((t) => t.status != 'Complete').length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        // Navy Curved Header + Avatar (Ref #11 & #12)
        FadeSlideIn(
          offsetY: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
          decoration: const BoxDecoration(
            color: AppTheme.navyPrimary,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppTheme.indigoAccent,
                    foregroundColor: Colors.white,
                    child: Text(
                      user.initials,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppTheme.greenSuccess,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user.email,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 10),
              StatusBadge.role(user.role.label),
            ],
          ),
        ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // 3-Column Stats (Ref #12)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      _StatCol('${tasks.length}', 'Total Tasks'),
                      const SizedBox(
                        height: 30,
                        child: VerticalDivider(width: 1),
                      ),
                      _StatCol('$completedCount', 'Completed'),
                      const SizedBox(
                        height: 30,
                        child: VerticalDivider(width: 1),
                      ),
                      _StatCol('$pendingCount', 'Active'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Grouped Tiles (Ref #11)
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: const Text(
                        'Designation',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        user.designation.isNotEmpty
                            ? user.designation
                            : user.role.label,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.verified_user_outlined),
                      title: const Text(
                        'Login Access',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(user.loginAccess),
                    ),
                    if (user.dateOfJoining != null) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text(
                          'Joined',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(user.dateOfJoining!),
                      ),
                    ],
                    const Divider(height: 1),
                    PressScale(
                      child: ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: const Text(
                          'Password & Security',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Update account password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showGeneralDialog<void>(
                            context: context,
                            barrierDismissible: true,
                            barrierLabel: 'Password & Security',
                            transitionDuration: AppMotion.resolve(
                              context,
                              AppMotion.normal,
                            ),
                            pageBuilder: (context, _, __) =>
                                const PasswordSettingsDialog(),
                            transitionBuilder: (context, anim, _, child) {
                              if (MediaQuery.disableAnimationsOf(context)) {
                                return child;
                              }
                              final curved = CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOutCubic,
                              );
                              return FadeTransition(
                                opacity: curved,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0.06, 0),
                                    end: Offset.zero,
                                  ).animate(curved),
                                  child: child,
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
              const SizedBox(height: 14),
              // Soft-tinted Log Out button (Ref #11)
              PressScale(
                child: SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFFEE2E2),
                      foregroundColor: AppTheme.redDanger,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => context.read<AuthProvider>().logout(),
                    icon: const Icon(Icons.logout),
                    label: const Text(
                      'Log Out',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final parsed = int.tryParse(value);
    return Expanded(
      child: Column(
        children: [
          parsed != null
              ? AnimatedCounter(
                  value: parsed,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryText(context),
                  ),
                )
              : Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryText(context),
                  ),
                ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}
