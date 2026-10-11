import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../routes/app_routes.dart';
import '../controllers/stress_assessment_controller.dart';
import '../widgets/acoustic_metrics_grid.dart';
import '../widgets/audio_waveform_widget.dart';

class VoiceRecordingView extends StatelessWidget {
  const VoiceRecordingView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ctrl = context.watch<StressAssessmentController>();

    final isRecording = ctrl.recordingState == RecordingState.recording;
    final isAnalyzing = ctrl.recordingState == RecordingState.analyzing;
    final isDone = ctrl.recordingState == RecordingState.completed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Stress Check'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ctrl.reset(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Reading prompt card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Standardized Reading Prompt',
                          style: theme.textTheme.titleSmall,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Read Aloud',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      '"${AppStrings.neutralPrompt}"',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      'Maintain your ordinary conversational tone and speak continuously for 5-8 seconds.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Waveform Display
              AudioWaveformWidget(
                isRecording: isRecording,
                height: 80,
              ),
              const SizedBox(height: AppDimensions.base),

              // Recording Timer or Status
              Text(
                isRecording
                    ? 'Recording: 00:0${ctrl.recordingSeconds} / 00:08'
                    : (isAnalyzing
                        ? 'Edge-AI Extracting Biomarkers (<3s)...'
                        : (isDone ? 'Acoustic Features Extracted' : 'Tap to Start Speaking')),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isRecording ? AppColors.secondary : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Big Animated Mic Button
              GestureDetector(
                onTap: isAnalyzing
                    ? null
                    : () {
                        if (isRecording) {
                          ctrl.stopAndExtractFeatures();
                        } else {
                          ctrl.startRecording();
                        }
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: isRecording
                          ? [AppColors.highStress, const Color(0xFFDC2626)]
                          : (isDone
                              ? [AppColors.flowState, const Color(0xFF059669)]
                              : [AppColors.primary, AppColors.secondary]),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isRecording ? AppColors.highStress : AppColors.primary)
                            .withValues(alpha: 0.4),
                        blurRadius: isRecording ? 32 : 18,
                        spreadRadius: isRecording ? 6 : 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    isRecording
                        ? Icons.stop_rounded
                        : (isDone ? Icons.check_rounded : Icons.mic_rounded),
                    size: 52,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              Text(
                AppStrings.privacyNotice,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Extracted Features Display
              if (isDone && ctrl.extractedFeatures != null) ...[
                AcousticMetricsGrid(features: ctrl.extractedFeatures!),
                const SizedBox(height: AppDimensions.xl),
                CustomButton(
                  label: ctrl.mode == AssessmentMode.combined
                      ? 'Continue to PSS-4 Questionnaire'
                      : 'Finalize & View Stress Score',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () async {
                    if (ctrl.mode == AssessmentMode.combined) {
                      Navigator.pushNamed(context, AppRoutes.pss4Survey);
                    } else {
                      final result = await ctrl.finalizeAssessment();
                      if (context.mounted) {
                        Navigator.pushReplacementNamed(
                          context,
                          AppRoutes.assessmentResult,
                          arguments: result,
                        );
                      }
                    }
                  },
                ),
              ],
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
