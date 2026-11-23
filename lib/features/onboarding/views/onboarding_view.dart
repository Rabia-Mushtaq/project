import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../routes/app_routes.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _slides = [
    {
      'title': 'Voice Stress Analysis',
      'desc':
          'Understand your cognitive stress non-invasively by analyzing subtle acoustic variations in your natural voice.',
      'icon': Icons.graphic_eq_rounded,
      'color': AppColors.primary,
    },
    {
      'title': 'Stress Questionnaires',
      'desc':
          'Track and calibrate your daily psychological stress with clinically validated psychometric assessments.',
      'icon': Icons.assignment_outlined,
      'color': AppColors.secondary,
    },
    {
      'title': 'Tasks & Productivity',
      'desc':
          'Manage your tasks with automatic time allocation based on difficulty and achieve your optimal flow state.',
      'icon': Icons.task_alt_rounded,
      'color': AppColors.flowState,
    },
  ];

  void _finish() {
    Navigator.pushReplacementNamed(context, AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          if (_currentIndex < _slides.length - 1)
            TextButton(
              onPressed: _finish,
              child: const Text('Skip'),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (idx) => setState(() => _currentIndex = idx),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  final color = slide['color'] as Color;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Minimal Clean Icon Container
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: isDark ? 0.16 : 0.1),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color.withValues(alpha: 0.25),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            slide['icon'] as IconData,
                            size: 64,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.xxl),

                        // Title
                        Text(
                          slide['title'] as String,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.md),

                        // Minimal Description
                        Text(
                          slide['desc'] as String,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation with Back, Indicators, Next / Get Started
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Column(
                children: [
                  // Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 7,
                        width: active ? 24 : 7,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.darkBorder,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppDimensions.xl),

                  // Back and Next / Get Started Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Back Button
                      if (_currentIndex > 0)
                        OutlinedButton.icon(
                          onPressed: () {
                            _pageController.previousPage(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeInOut,
                            );
                          },
                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                          label: const Text('Back'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(96, 46),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        )
                      else
                        const SizedBox(width: 96),

                      // Next / Get Started Button
                      ElevatedButton.icon(
                        onPressed: () {
                          if (_currentIndex == _slides.length - 1) {
                            _finish();
                          } else {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeInOut,
                            );
                          }
                        },
                        icon: Icon(
                          _currentIndex == _slides.length - 1
                              ? Icons.check_circle_outline_rounded
                              : Icons.arrow_forward_rounded,
                          size: 16,
                        ),
                        label: Text(
                          _currentIndex == _slides.length - 1 ? 'Get Started' : 'Next',
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(
                            _currentIndex == _slides.length - 1 ? 140 : 100,
                            46,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
