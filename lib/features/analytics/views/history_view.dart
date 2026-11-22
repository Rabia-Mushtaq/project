import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/daily_plan_model.dart';
import '../../dashboard/controllers/daily_plan_controller.dart';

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
    final dailyPlan = context.watch<DailyPlanController>();
    final stressMetrics = dailyPlan.metrics
        .where((metric) => metric.stressLabel != null)
        .toList()
        .reversed
        .toList();
    final productivityMetrics = dailyPlan.metrics
        .where((metric) => metric.productivityScore != null)
        .toList()
        .reversed
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Longitudinal History'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Stress by Day'),
            Tab(text: 'Productivity by Day'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            stressMetrics.isEmpty
                ? const EmptyStateView(
                    title: 'No Stress Logs',
                    description: 'Complete a voice assessment to record a stress label for the day.',
                  )
                : ListView.separated(
                    padding: AppDimensions.screenPadding,
                    itemCount: stressMetrics.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) =>
                        _buildStressCard(theme, stressMetrics[index]),
                  ),
            productivityMetrics.isEmpty
                ? const EmptyStateView(
                    title: 'No Productivity Logs',
                    description: 'Complete daily tasks to record a productivity score for the day.',
                  )
                : ListView.separated(
                    padding: AppDimensions.screenPadding,
                    itemCount: productivityMetrics.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) => _buildProductivityCard(
                      theme,
                      productivityMetrics[index],
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildStressCard(ThemeData theme, DailyMetric item) {
    final recordedAt = item.stressRecordedAt ?? item.date;
    final confidence = item.stressConfidence;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEE, MMM d, yyyy').format(item.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Flexible(child: StatusBadge(label: item.stressLabel ?? '---')),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 16,
            runSpacing: AppDimensions.xs,
            children: [
              Text(
                'Time: ${DateFormat('hh:mm a').format(recordedAt)}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                confidence == null
                    ? 'Confidence: ---'
                    : 'Confidence: ${confidence.toStringAsFixed(1)}%',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductivityCard(ThemeData theme, DailyMetric item) {
    final score = item.productivityScore ?? 0.0;
    final progress = score.clamp(0.0, 100.0) / 100.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEE, MMM d, yyyy').format(item.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Flexible(
                child: StatusBadge(label: item.productivityLabel ?? '---'),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 16,
            runSpacing: AppDimensions.xs,
            children: [
              Text(
                'Score: ${score.toStringAsFixed(1)}/100',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Label: ${item.productivityLabel ?? '---'}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                'Completed Tasks: ${item.completedTasks ?? 0}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: theme.dividerColor.withValues(alpha: 0.35),
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
