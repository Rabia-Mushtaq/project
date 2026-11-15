import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/recommendation_model.dart';
import '../../../data/repositories/productivity_repository.dart';
import '../../../routes/app_routes.dart';

class RecommendationsView extends StatefulWidget {
  const RecommendationsView({super.key});

  @override
  State<RecommendationsView> createState() => _RecommendationsViewState();
}

class _RecommendationsViewState extends State<RecommendationsView> {
  List<RecommendationModel> _items = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadRecs();
  }

  void _loadRecs() async {
    final repo = context.read<ProductivityRepository>();
    final recs = await repo.getRecommendations();
    if (mounted) {
      setState(() {
        _items = recs;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final filtered = _selectedCategory == 'All'
        ? _items
        : _items.where((r) => r.category.name.toLowerCase() == _selectedCategory.toLowerCase()).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coping & Active Interventions'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Category Filter
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All Coping Strategies'),
                    selected: _selectedCategory == 'All',
                    onSelected: (_) => setState(() => _selectedCategory = 'All'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Breathing'),
                    selected: _selectedCategory == 'breathing',
                    onSelected: (_) => setState(() => _selectedCategory = 'breathing'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Micro-Breaks'),
                    selected: _selectedCategory == 'breakTime',
                    onSelected: (_) => setState(() => _selectedCategory = 'breakTime'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Task Strategy'),
                    selected: _selectedCategory == 'taskStrategy',
                    onSelected: (_) => setState(() => _selectedCategory = 'taskStrategy'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                      padding: AppDimensions.screenPadding,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.md),
                      itemBuilder: (context, index) {
                        final rec = filtered[index];
                        return AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: StatusBadge(label: '${rec.durationMinutes} Min Session'),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'For ${rec.triggerStressLevel} Stress',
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
                                rec.title,
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(rec.description, style: theme.textTheme.bodyMedium),
                              const SizedBox(height: AppDimensions.md),
                              Text(
                                'Protocol Steps:',
                                style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              ...rec.steps.map((step) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                                        Expanded(child: Text(step, style: theme.textTheme.bodySmall)),
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: AppDimensions.md),
                              if (rec.category == RecommendationCategory.breathing)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(double.infinity, 42),
                                  ),
                                  icon: const Icon(Icons.air_rounded, size: 18),
                                  label: Text(rec.actionLabel),
                                  onPressed: () {
                                    Navigator.pushNamed(context, AppRoutes.breathingExercise);
                                  },
                                ),
                            ],
                          ),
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
