import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../controllers/analytics_controller.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final analytics = context.watch<AnalyticsController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Longitudinal History'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Biometric Stress Logs'),
            Tab(text: 'Productivity Logs'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Stress Logs
            analytics.stressLogs.isEmpty
                ? const EmptyStateView(
                    title: 'No Stress Logs',
                    description: 'Complete a voice or survey check to generate records.',
                  )
                : ListView.separated(
                    padding: AppDimensions.screenPadding,
                    itemCount: analytics.stressLogs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) {
                      final item = analytics.stressLogs[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(child: StatusBadge(label: item.stressLabel)),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    Formatters.formatDateTime(item.dateTime),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              '"${item.transcript}"',
                              style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            const Divider(),
                            const SizedBox(height: AppDimensions.xs),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  Text('Jitter: ${item.jitterVal}%', style: const TextStyle(fontSize: 11)),
                                  Text('Shimmer: ${item.shimmerVal}%', style: const TextStyle(fontSize: 11)),
                                  Text('F0: ${item.pitchF0.toInt()} Hz', style: const TextStyle(fontSize: 11)),
                                  if (item.pss4Score != null)
                                    Text('PSS-4: ${item.pss4Score}/16', style: const TextStyle(fontSize: 11)),
                                ],
                              ),
                            ),
                            if (item.taskTitle != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.assignment_outlined, size: 14, color: AppColors.primaryLight),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      'Linked Task: ${item.taskTitle}',
                                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),

            // Tab 2: Productivity Logs
            analytics.productivityLogs.isEmpty
                ? const EmptyStateView(
                    title: 'No Productivity Logs',
                    description: 'Work with the focus timer to correlate session velocity.',
                  )
                : ListView.separated(
                    padding: AppDimensions.screenPadding,
                    itemCount: analytics.productivityLogs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) {
                      final item = analytics.productivityLogs[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(child: StatusBadge(label: item.predictedState)),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    Formatters.formatDateTime(item.createdAt),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            if (item.taskTitle != null)
                              Text(
                                item.taskTitle!,
                                style: theme.textTheme.titleSmall,
                              ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    'Task Velocity: ${item.velocityScore.toStringAsFixed(1)} items/hr',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    'Yerkes Y: ${(item.yerkesPerformance * 100).toInt()}%',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.flowState,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
