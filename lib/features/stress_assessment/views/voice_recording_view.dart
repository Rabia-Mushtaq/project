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
import '../widgets/audio_waveform_widget.dart';
import '../widgets/stress_probability_card.dart';

class VoiceRecordingView extends StatefulWidget {
  const VoiceRecordingView({super.key});

  @override
  State<VoiceRecordingView> createState() => _VoiceRecordingViewState();
}

class _VoiceRecordingViewState extends State<VoiceRecordingView> {
  bool _disclaimerAccepted = false;
  bool _postponedNotice = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDisclaimerDialog(isInitialPrompt: true);
    });
  }

  Future<bool> _showDisclaimerDialog({bool isInitialPrompt = false}) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !isInitialPrompt,
      builder: (ctx) {
        final theme = Theme.of(ctx);

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 8,
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: AppColors.primaryLight,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Assessment Protocol',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Before Starting Voice Stress Assessment:',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _disclaimerItem(
                    ctx,
                    '1',
                    'Quiet Environment',
                    'Please move to a quiet room with minimal background noise.',
                  ),
                  _disclaimerItem(
                    ctx,
                    '3',
                    'Wake-Up Delay',
                    'If you have just woken up, wait at least 10 minutes before recording.',
                  ),
                  _disclaimerItem(
                    ctx,
                    '4',
                    'Voice Tone Reliability',
                    'Voice tone when drowsy, or newly awake can cause false stress predictions.',
                  ),
                  _disclaimerItem(
                    ctx,
                    '5',
                    'Postpone if sleepy',
                    'Postpone the assessment if you are feeling very sleepy.',
                  ),
                  _disclaimerItem(
                    ctx,
                    '6',
                    'Non-Clinical Estimate',
                    'This AI tool provides cognitive stress estimates and is not a substitute for clinical diagnosis.',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text(
                      'I Understand & Continue',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    final accepted = result ?? false;
    if (mounted) {
      setState(() {
        _disclaimerAccepted = accepted;
        _postponedNotice = !accepted;
      });
    }
    return accepted;
  }

  Widget _disclaimerItem(
    BuildContext ctx,
    String number,
    String heading,
    String description,
  ) {
    final theme = Theme.of(ctx);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryLight,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  height: 1.3,
                ),
                children: [
                  TextSpan(
                    text: '$heading: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleStartRecording(StressAssessmentController ctrl) async {
    if (!_disclaimerAccepted) {
      final accepted = await _showDisclaimerDialog(isInitialPrompt: false);
      if (!accepted) return;
    }
    ctrl.startRecording();
  }

  Color _textStressColor(String? label) {
    if (label == null) return AppColors.underArousal;
    final lower = label.toLowerCase();
    if (lower.contains('high')) return AppColors.highStress;
    if (lower.contains('low')) return AppColors.flowState;
    return AppColors.moderateStress;
  }

  String _getStressFeedback(String? label) {
    if (label == null) return '';
    final lower = label.toLowerCase();
    if (lower.contains('low')) {
      return 'Cognitive state is calm and receptive. Ideal for creative problem solving, strategic planning, or deep focused work.';
    } else if (lower.contains('high')) {
      return 'Elevated cognitive load or acoustic tension detected. Consider taking a short pause or doing a 5-minute breathing session.';
    } else {
      return 'Moderate arousal detected (Yerkes-Dodson optimal zone). You are alert and ready for execution. Pace yourself to maintain flow.';
    }
  }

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
        title: const Text('Stress Predictor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'View Guidelines & Protocol',
            onPressed: () => _showDisclaimerDialog(isInitialPrompt: false),
          ),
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
              // Guidelines Status / Postponed Notice
              if (_postponedNotice && !_disclaimerAccepted) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.moderateStress.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(
                      color: AppColors.moderateStress.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            color: AppColors.moderateStress,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Assessment Postponed',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: AppColors.moderateStress,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'For accurate results, record only when fully awake (at least 10 minutes after waking) and in a quiet space.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'Go Back',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                _showDisclaimerDialog(isInitialPrompt: false),
                            child: const Text(
                              'Review & Continue',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
              ] else if (_disclaimerAccepted) ...[
                InkWell(
                  onTap: () => _showDisclaimerDialog(isInitialPrompt: false),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.flowState.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.flowState.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 14,
                          color: AppColors.flowState,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Protocol Verified (Quiet & Alert)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.flowState,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.info_outline,
                          size: 12,
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
              ],

              Text(
                AppStrings.todayFeelingQuestion,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Waveform Display
              AudioWaveformWidget(isRecording: isRecording, height: 70),
              const SizedBox(height: AppDimensions.base),

              // Recording Status & Duration Display
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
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
                        : (isDone
                              ? AppColors.flowState.withValues(alpha: 0.4)
                              : AppColors.darkBorder),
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
                                  : (isDone
                                        ? AppColors.flowState
                                        : AppColors.primary)),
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
                                        ? 'Stress Predictor Running...'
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
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ctrl.errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: AppColors.error,
                          size: 20,
                        ),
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
                          _handleStartRecording(ctrl);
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
                        color:
                            (isRecording
                                    ? AppColors.highStress
                                    : AppColors.primary)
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
                              : (isDone
                                    ? Icons.check_rounded
                                    : Icons.mic_rounded),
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
                      backgroundColor: isRecording
                          ? Colors.grey
                          : AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.mic, size: 16),
                    label: const Text(
                      'Start Recording',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: (isRecording || isAnalyzing)
                        ? null
                        : () => _handleStartRecording(ctrl),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRecording
                          ? AppColors.highStress
                          : Colors.grey,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.stop, size: 16),
                    label: const Text(
                      'Stop Recording',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: isRecording ? () => ctrl.stopRecording() : null,
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (isRecorded || isDone)
                          ? AppColors.flowState
                          : Colors.grey,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: isAnalyzing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.upload_rounded, size: 16),
                    label: const Text(
                      'Submit Audio',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: (isRecorded && !isAnalyzing)
                        ? () => ctrl.submitAudioToBackend()
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // --- AI STRESS PREDICTION RESULT CARD ---
              if (isDone && ctrl.predictedStressLabel != null) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: AppColors.primaryLight,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Stress Predictor Result',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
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
                                  'Predicted Stress Level',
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
                                    color:
                                        ctrl.predictedStressLabel!
                                            .toLowerCase()
                                            .contains('high')
                                        ? AppColors.highStress
                                        : (ctrl.predictedStressLabel!
                                                  .toLowerCase()
                                                  .contains('low')
                                              ? AppColors.flowState
                                              : AppColors.moderateStress),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: theme.dividerColor,
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Confidence Score',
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
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.md),

                      // Actionable Feedback & Recommendation Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                          border: Border.all(
                            color:
                                ctrl.predictedStressLabel!
                                    .toLowerCase()
                                    .contains('high')
                                ? AppColors.highStress.withValues(alpha: 0.3)
                                : (ctrl.predictedStressLabel!
                                          .toLowerCase()
                                          .contains('low')
                                      ? AppColors.flowState.withValues(
                                          alpha: 0.3,
                                        )
                                      : AppColors.moderateStress.withValues(
                                          alpha: 0.3,
                                        )),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.psychology_outlined,
                              size: 20,
                              color:
                                  ctrl.predictedStressLabel!
                                      .toLowerCase()
                                      .contains('high')
                                  ? AppColors.highStress
                                  : (ctrl.predictedStressLabel!
                                            .toLowerCase()
                                            .contains('low')
                                        ? AppColors.flowState
                                        : AppColors.moderateStress),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cognitive Assessment Feedback',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _getStressFeedback(
                                      ctrl.predictedStressLabel,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],

              if (isDone) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.subject_rounded,
                            color: AppColors.primaryLight,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Transcribed Text',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      SelectableText(
                        ctrl.transcript != null && ctrl.transcript!.trim().isNotEmpty
                            ? ctrl.transcript!
                            : StressAssessmentController.emptyAudioMessage,
                        style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.text_fields_rounded,
                            color: AppColors.primaryLight,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Text Stress Result',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (ctrl.textStressLabel != null) ...[
                            const SizedBox(width: AppDimensions.sm),
                            Flexible(
                              child: StatusBadge(label: ctrl.textStressLabel!),
                            ),
                          ],
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Label',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ctrl.textStressLabel ?? '---',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _textStressColor(
                                      ctrl.textStressLabel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 42,
                            color: theme.dividerColor,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Confidence',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ctrl.textConfidenceScore == null
                                      ? '---'
                                      : '${(ctrl.textConfidenceScore! * 100).clamp(0.0, 100.0).toStringAsFixed(1)}%',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (ctrl.textModelName == 'keyword_fallback') ...[
                        const SizedBox(height: AppDimensions.md),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusMd,
                            ),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 16,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Keyword fallback was used because the trained text model was unavailable.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.warning,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],

              // Predicted Class Probabilities Display
              if (isDone && ctrl.classProbabilities.isNotEmpty) ...[
                StressProbabilityCard(probabilities: ctrl.classProbabilities),
                const SizedBox(height: AppDimensions.lg),
                CustomButton(
                  label: 'View Voice Analysis Result',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () async {
                    final result =
                        ctrl.latestResult ?? await ctrl.finalizeAssessment();
                    if (context.mounted) {
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.assessmentResult,
                        arguments: result,
                      );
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
