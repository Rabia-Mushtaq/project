import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../controllers/profile_controller.dart';

class FeedbackView extends StatefulWidget {
  const FeedbackView({super.key});

  @override
  State<FeedbackView> createState() => _FeedbackViewState();
}

class _FeedbackViewState extends State<FeedbackView> {
  int _rating = 5;
  bool _accuracyMatch = true;
  String _category = 'Prediction Accuracy';
  final _commentController = TextEditingController();

  final List<String> _categories = [
    'Prediction Accuracy',
    'Voice Feature Quality',
    'Task Velocity Measurement',
    'Coping Interventions',
    'General Usability',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<ProfileController>().loadFeedbacks();
      }
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submit() async {
    final profile = context.read<ProfileController>();
    final success = await profile.submitFeedback(
      rating: _rating,
      description: _commentController.text.trim().isNotEmpty
          ? _commentController.text.trim()
          : 'Evaluation recorded for FYP model calibration.',
      accuracyMatch: _accuracyMatch,
      category: _category,
    );

    if (success && mounted) {
      _commentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you! Feedback saved to local research database.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.watch<ProfileController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Model & App Feedback')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Help Calibrate CogniVoice',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Your input refines our Edge-AI Multi-Layer Perceptron (MLP) classification weights.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.lg),

              // Feedback Form Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Prediction Accuracy Rating', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppDimensions.sm),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: List.generate(5, (index) {
                        final star = index + 1;
                        return IconButton(
                          iconSize: 34,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                          icon: Icon(
                            star <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: AppColors.warning,
                          ),
                          onPressed: () => setState(() => _rating = star),
                        );
                      }),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    const Divider(),
                    const SizedBox(height: AppDimensions.sm),
                    Text('Did the detected stress match how you felt?', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _accuracyMatch
                                  ? AppColors.flowState.withValues(alpha: 0.15)
                                  : null,
                              side: BorderSide(
                                color: _accuracyMatch ? AppColors.flowState : AppColors.darkBorder,
                              ),
                            ),
                            icon: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                            label: const Text('Yes, Accurately'),
                            onPressed: () => setState(() => _accuracyMatch = true),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: !_accuracyMatch
                                  ? AppColors.warning.withValues(alpha: 0.15)
                                  : null,
                              side: BorderSide(
                                color: !_accuracyMatch ? AppColors.warning : AppColors.darkBorder,
                              ),
                            ),
                            icon: const Icon(Icons.thumb_down_alt_outlined, size: 16),
                            label: const Text('Felt Different'),
                            onPressed: () => setState(() => _accuracyMatch = false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Text('Evaluation Domain', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppDimensions.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _category = val);
                      },
                    ),
                    const SizedBox(height: AppDimensions.md),
                    CustomTextField(
                      controller: _commentController,
                      label: 'Observations or Notes',
                      hint: 'Describe vocal context (e.g. fatigue, caffeine, quiet room)...',
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppDimensions.lg),
                    CustomButton(
                      label: 'Submit Evaluation',
                      isLoading: profile.isSubmittingFeedback,
                      icon: Icons.send_rounded,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Recent Submissions
              Text('Your Submitted Feedback', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppDimensions.sm),
              ...profile.feedbacks.map((fb) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: List.generate(5, (i) {
                                return Icon(
                                  i < fb.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                                  size: 16,
                                  color: AppColors.warning,
                                );
                              }),
                            ),
                            Text(
                              Formatters.formatDate(fb.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(fb.description, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Category: ${fb.category}',
                          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.primaryLight, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
