import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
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
    final isRecorded = ctrl.recordingState == RecordingState.recorded;
    final isAnalyzing = ctrl.recordingState == RecordingState.analyzing;
    final isDone = ctrl.recordingState == RecordingState.completed;
    final hasError = ctrl.recordingState == RecordingState.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('WavLM AI Stress Lab'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reset Recording',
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
                        Expanded(
                          child: Text(
                            'Standardized Reading Prompt',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'WavLM 16kHz',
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
                      'Speak naturally for 3-8 seconds. The audio is streamed to the backend WavLM model.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Waveform Display
              AudioWaveformWidget(
                isRecording: isRecording,
                height: 70,
              ),
              const SizedBox(height: AppDimensions.base),

              // Recording Status & Duration Display
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isRecording
                      ? AppColors.highStress.withValues(alpha: 0.12)
                      : (isDone
                          ? AppColors.flowState.withValues(alpha: 0.12)
                          : theme.cardTheme.color),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isRecording
                        ? AppColors.highStress.withValues(alpha: 0.4)
                        : (isDone ? AppColors.flowState.withValues(alpha: 0.4) : AppColors.darkBorder),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isRecording
                            ? AppColors.highStress
                            : (isAnalyzing
                                ? AppColors.warning
                                : (isDone ? AppColors.flowState : AppColors.primary)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isRecording
                            ? 'Recording: 00:0${ctrl.recordingSeconds} / 00:10'
                            : (isRecorded
                                ? 'Audio Recorded (${ctrl.recordingSeconds}s) - Ready to Submit'
                                : (isAnalyzing
                                    ? 'WavLM Model Running Inference...'
                                    : (isDone
                                        ? 'AI Prediction Completed'
                                        : 'Microphone Ready'))),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isRecording ? AppColors.highStress : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Error banner if any
              if (hasError && ctrl.errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ctrl.errorMessage!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, color: AppColors.error, size: 20),
                        onPressed: () => ctrl.reset(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],

              // Central Animated Mic Button
              GestureDetector(
                onTap: isAnalyzing
                    ? null
                    : () {
                        if (isRecording) {
                          ctrl.stopRecording();
                        } else if (!isDone) {
                          ctrl.startRecording();
                        }
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(26),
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
                  child: isAnalyzing
                      ? const SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3.5,
                          ),
                        )
                      : Icon(
                          isRecording
                              ? Icons.stop_rounded
                              : (isDone ? Icons.check_rounded : Icons.mic_rounded),
                          size: 48,
                          color: Colors.white,
                        ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),

              // Explicit Action Buttons: Start Recording, Stop Recording, Submit Audio
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRecording ? Colors.grey : AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.mic, size: 16),
                    label: const Text('Start Recording', style: TextStyle(fontSize: 12)),
                    onPressed: (isRecording || isAnalyzing) ? null : () => ctrl.startRecording(),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRecording ? AppColors.highStress : Colors.grey,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.stop, size: 16),
                    label: const Text('Stop Recording', style: TextStyle(fontSize: 12)),
                    onPressed: isRecording ? () => ctrl.stopRecording() : null,
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (isRecorded || isDone) ? AppColors.flowState : Colors.grey,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: isAnalyzing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.upload_rounded, size: 16),
                    label: const Text('Submit Audio', style: TextStyle(fontSize: 12)),
                    onPressed: (isRecorded && !isAnalyzing) ? () => ctrl.submitAudioToBackend() : null,
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // --- AI STRESS PREDICTION RESULT CARD ---
              if (isDone && ctrl.predictedStressLabel != null) ...[
                AppCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'WavLM AI Stress Prediction',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          StatusBadge(label: ctrl.predictedStressLabel!),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Predicted Stress',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ctrl.predictedStressLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: ctrl.predictedStressLabel!.toLowerCase().contains('high')
                                        ? AppColors.highStress
                                        : (ctrl.predictedStressLabel!.toLowerCase().contains('low')
                                            ? AppColors.flowState
                                            : AppColors.moderateStress),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(width: 1, height: 40, color: theme.dividerColor),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Model Confidence',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${ctrl.predictedConfidenceScore?.toStringAsFixed(1)}%',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],

              // Acoustic Metrics Display
              if (isDone && ctrl.extractedFeatures != null) ...[
                AcousticMetricsGrid(features: ctrl.extractedFeatures!),
                const SizedBox(height: AppDimensions.lg),
                CustomButton(
                  label: ctrl.mode == AssessmentMode.combined
                      ? 'Continue to PSS-4 Questionnaire'
                      : 'Finalize & View Comprehensive Report',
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
