import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../routes/app_routes.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends StatelessWidget {
  final VoidCallback? onOpenDrawer;

  const ProfileView({super.key, this.onOpenDrawer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.watch<ProfileController>();
    final dashboard = context.watch<DashboardController>();

    return Scaffold(
      appBar: AppBar(
        leading: onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                tooltip: 'Open navigation',
                onPressed: onOpenDrawer,
              )
            : null,
        title: const Text('Researcher Profile'),
        actions: [
          IconButton(
            icon: Icon(
              profile.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () => profile.toggleTheme(!profile.isDarkMode),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            children: [
              // Avatar & Profile Info Card
              AppCard(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 46,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 50,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Consumer<AuthController>(
                      builder: (context, auth, child) {
                        final user = auth.user;
                        return Column(
                          children: [
                            Text(user?.fullName ?? 'CogniVoice User', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(user?.role ?? 'user', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryLight)),
                            const SizedBox(height: 4),
                            Text(user?.email ?? '', style: theme.textTheme.bodySmall),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Academic Research Stats Row
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text('${dashboard.recentStress.length}', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text('Voice Checks', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text('${dashboard.focusMinutesTotal}m', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text('Focus Minutes', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text('${dashboard.completedTasksCount}', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text('Tasks Done', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // Navigation Options List
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MenuTile(
                      icon: Icons.rate_review_outlined,
                      title: 'Feedback',
                      subtitle: 'Rate system inferences and submit feedback',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.feedback),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.settings_outlined,
                      title: 'System Settings & Privacy',
                      subtitle: 'Dark mode, data retention, and FYP details',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          ),
          child: Icon(icon, color: AppColors.primaryLight, size: 20),
        ),
        title: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontSize: 14)),
        subtitle: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
        onTap: onTap,
      ),
    );
  }
}
