import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_card.dart';

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privacy Policy',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Your privacy and biometric data security are our highest priority.',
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
                          Icons.security_rounded,
                          color: AppColors.primaryLight,
                          size: 28,
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: Text(
                            'Policy Content Update',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Text(
                      'The full formal Privacy Policy document is currently being finalized in accordance with academic and institutional research ethics guidelines. This section will be updated soon with complete details.',
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: AppDimensions.base),
                    Text(
                      'Key Principles:',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryLight,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      '1. Voice recordings are processed solely for real-time acoustic feature extraction.\n'
                      '2. Raw audio buffers are purged promptly following feature analysis.\n'
                      '3. Psychometric survey responses are stored securely in local database tables.\n'
                      '4. Data is used strictly for cognitive stress prediction and productivity insights.',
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
