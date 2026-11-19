import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class AudioWaveformWidget extends StatefulWidget {
  final bool isRecording;
  final double height;

  const AudioWaveformWidget({
    super.key,
    required this.isRecording,
    this.height = 70.0,
  });

  @override
  State<AudioWaveformWidget> createState() => _AudioWaveformWidgetState();
}

class _AudioWaveformWidgetState extends State<AudioWaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    if (widget.isRecording) {
      _animController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AudioWaveformWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording && !oldWidget.isRecording) {
      _animController.repeat();
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _animController.stop();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(28, (index) {
              double barHeight;
              if (widget.isRecording) {
                // Dynamic fluctuating waveform
                final factor = sin((index / 28.0) * pi);
                final noise = (_random.nextDouble() * 0.4) + 0.6;
                barHeight = (widget.height * 0.85 * factor * noise).clamp(6.0, widget.height);
              } else {
                barHeight = 6.0;
              }

              return AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                width: 4,
                height: barHeight,
                decoration: BoxDecoration(
                  color: widget.isRecording ? AppColors.secondary : AppColors.darkBorder,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: widget.isRecording
                      ? [
                          BoxShadow(
                            color: AppColors.secondary.withValues(alpha: 0.4),
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
