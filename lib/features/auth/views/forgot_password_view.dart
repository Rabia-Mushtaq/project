import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _emailController = TextEditingController(text: 'unabia.sahar@kfueit.edu.pk');
  final _otpController = TextEditingController();
  bool _otpSent = false;
  int _timerSeconds = 60;
  Timer? _countdown;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _countdown?.cancel();
    super.dispose();
  }

  void _sendOtp() {
    setState(() {
      _otpSent = true;
      _timerSeconds = 60;
    });
    _countdown?.cancel();
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_timerSeconds > 0) {
        setState(() => _timerSeconds--);
      } else {
        timer.cancel();
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('OTP sent to ${_emailController.text}. Demo code: 7392'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _verifyAndReset() {
    if (_otpController.text.trim() == '7392' || _otpController.text.length == 4) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.flowState),
              SizedBox(width: 8),
              Text('Password Reset'),
            ],
          ),
          content: const Text(
            'Your password has been successfully reset. A temporary login credential was sent to your email.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Text('Back to Sign In'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid code. Enter 7392 for demo verification.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Account Recovery',
                style: theme.textTheme.displayMedium,
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Enter your verified university email to receive a secure authorization code.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.xl),
              CustomTextField(
                controller: _emailController,
                label: 'Institutional Email',
                hint: 'name@kfueit.edu.pk',
                prefixIcon: Icons.email_outlined,
                validator: Validators.email,
              ),
              const SizedBox(height: AppDimensions.base),
              if (!_otpSent)
                CustomButton(
                  label: 'Send Recovery Code',
                  icon: Icons.send_rounded,
                  onPressed: _sendOtp,
                )
              else ...[
                CustomTextField(
                  controller: _otpController,
                  label: '4-Digit Authorization Code',
                  hint: 'Enter 7392',
                  prefixIcon: Icons.lock_clock_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _timerSeconds > 0
                          ? 'Resend available in ${_timerSeconds}s'
                          : 'Code expired',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (_timerSeconds == 0)
                      TextButton(
                        onPressed: _sendOtp,
                        child: const Text('Resend Code'),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.base),
                CustomButton(
                  label: 'Verify & Reset Password',
                  icon: Icons.check_rounded,
                  onPressed: _verifyAndReset,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
