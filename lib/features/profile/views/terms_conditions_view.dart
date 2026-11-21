import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';

class TermsConditionsView extends StatelessWidget {
  const TermsConditionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms & Conditions'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Terms & Conditions',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Terms of use, disclaimers, and academic research guidelines.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.lg),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.gavel_rounded,
                          color: AppColors.primaryLight,
                          size: 28,
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: Text(
                            'Terms Content Update',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Text(
                      'The full legal Terms and Conditions agreement is being reviewed and will be updated soon. Please review the following key usage guidelines in the interim.',
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: AppDimensions.base),
                    Text(
                      'Important Terms & Disclaimers:',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      '1. Non-Clinical Use: CogniVoice provides AI-driven cognitive stress estimations for productivity tracking and research. It is not intended as medical or psychiatric diagnosis.\n'
                      '2. User Discretion: Task management, time allocations, and breathing exercises are suggestions to assist personal productivity.\n'
                      '3. Academic Research: The software is developed as a university Final Year Project at KFUEIT.',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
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
