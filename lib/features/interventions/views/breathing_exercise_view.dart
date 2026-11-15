import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/custom_button.dart';

class BreathingExerciseView extends StatefulWidget {
  const BreathingExerciseView({super.key});

  @override
  State<BreathingExerciseView> createState() => _BreathingExerciseViewState();
}

class _BreathingExerciseViewState extends State<BreathingExerciseView>
    with TickerProviderStateMixin {
  late AnimationController _circleAnim;
  late Animation<double> _scaleAnimation;

  Timer? _phaseTimer;
  int _phaseSeconds = 4;
  String _currentPhase = 'Inhale'; // 'Inhale' (4s), 'Hold' (7s), 'Exhale' (8s)
  int _currentCycle = 1;
  final int _totalCycles = 4;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _circleAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.25).animate(
      CurvedAnimation(parent: _circleAnim, curve: Curves.easeInOut),
    );

    _startBreathingCycle();
  }

  void _startBreathingCycle() {
    _currentPhase = 'Inhale';
    _phaseSeconds = 4;
    _circleAnim.duration = const Duration(seconds: 4);
    _circleAnim.forward();

    _runPhaseCountdown(() {
      // Hold phase
      if (!mounted || !_isActive) return;
      setState(() {
        _currentPhase = 'Hold';
        _phaseSeconds = 7;
      });

      _runPhaseCountdown(() {
        // Exhale phase
        if (!mounted || !_isActive) return;
        setState(() {
          _currentPhase = 'Exhale';
          _phaseSeconds = 8;
        });
        _circleAnim.duration = const Duration(seconds: 8);
        _circleAnim.reverse();

        _runPhaseCountdown(() {
          if (!mounted || !_isActive) return;
          if (_currentCycle < _totalCycles) {
            setState(() {
              _currentCycle++;
            });
            _startBreathingCycle();
          } else {
            setState(() {
              _isActive = false;
              _currentPhase = 'Complete';
            });
          }
        });
      });
    });
  }

  void _runPhaseCountdown(VoidCallback onDone) {
    _phaseTimer?.cancel();
    _phaseTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_isActive) {
        t.cancel();
        return;
      }
      if (_phaseSeconds > 1) {
        setState(() => _phaseSeconds--);
      } else {
        t.cancel();
        onDone();
      }
    });
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _circleAnim.dispose();
    super.dispose();
  }

  Color _getPhaseColor() {
    switch (_currentPhase) {
      case 'Inhale':
        return AppColors.secondary;
      case 'Hold':
        return AppColors.primary;
      case 'Exhale':
        return AppColors.flowState;
      default:
        return AppColors.flowState;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phaseColor = _getPhaseColor();

    return Scaffold(
      appBar: AppBar(
        title: const Text('4-7-8 Breathing Reset'),
      ),
      body: SafeArea(
        child: Padding(
          padding: AppDimensions.screenPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  Text(
                    'Parasympathetic Calibration',
                    style: theme.textTheme.displayMedium?.copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cycle $_currentCycle of $_totalCycles: Regulating vocal fold stiffness',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),

              // Animated Breathing Circle
              AnimatedBuilder(
                animation: _circleAnim,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: phaseColor.withValues(alpha: 0.12),
                        border: Border.all(color: phaseColor, width: 4),
                        boxShadow: [
                          BoxShadow(
                            color: phaseColor.withValues(alpha: 0.35),
                            blurRadius: 36,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _currentPhase,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: phaseColor,
                              ),
                            ),
                            if (_isActive) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${_phaseSeconds}s',
                                style: theme.textTheme.displayMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 4),
                              const Icon(Icons.check_circle_rounded, color: AppColors.flowState, size: 36),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Bottom Info and Action
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.darkCard,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.darkBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _PhaseItem(label: 'Inhale', duration: '4 sec', isActive: _currentPhase == 'Inhale'),
                        ),
                        Expanded(
                          child: _PhaseItem(label: 'Hold', duration: '7 sec', isActive: _currentPhase == 'Hold'),
                        ),
                        Expanded(
                          child: _PhaseItem(label: 'Exhale', duration: '8 sec', isActive: _currentPhase == 'Exhale'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xl),
                  CustomButton(
                    label: _isActive ? 'Finish Exercise' : 'Return to Dashboard',
                    variant: _isActive ? ButtonVariant.outlined : ButtonVariant.primary,
                    icon: Icons.check_circle_outline,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: AppDimensions.base),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhaseItem extends StatelessWidget {
  final String label;
  final String duration;
  final bool isActive;

  const _PhaseItem({
    required this.label,
    required this.duration,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive ? AppColors.primaryLight : null,
          ),
        ),
        Text(
          duration,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: isActive ? AppColors.primaryLight : AppColors.darkTextSecondary,
          ),
        ),
      ],
    );
  }
}
