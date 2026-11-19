import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'unabia.sahar@kfueit.edu.pk');
  final _passwordController = TextEditingController(text: 'cognivoice2026');
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (_formKey.currentState?.validate() ?? false) {
      final auth = context.read<AuthController>();
      final success = await auth.login(
        _emailController.text,
        _passwordController.text,
      );
      if (success && mounted) {
        Navigator.pushReplacementNamed(context, AppRoutes.mainShell);
      }
    }
  }

  void _prefill(String email) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = 'cognivoice2026';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Sign In')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppDimensions.xl),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      ),
                      child: const Icon(
                        Icons.graphic_eq_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.appName,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'KFUEIT Research Portal',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xxl),
                Text(
                  'Welcome Back',
                  style: theme.textTheme.displayMedium,
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'Sign in to access your cognitive stress & velocity metrics.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.xl),
                CustomTextField(
                  controller: _emailController,
                  label: 'Institutional Email',
                  hint: 'name@kfueit.edu.pk',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppDimensions.base),
                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Enter your password',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _rememberMe,
                          activeColor: AppColors.primary,
                          onChanged: (val) => setState(() => _rememberMe = val ?? true),
                        ),
                        Text('Remember me', style: theme.textTheme.bodySmall),
                      ],
                    ),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
                      child: const Text('Forgot Password?'),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.base),
                CustomButton(
                  label: 'Sign In',
                  isLoading: auth.isLoading,
                  icon: Icons.login_rounded,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: AppDimensions.xl),
                Center(
                  child: Text(
                    'Quick Fill Demo Profiles',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ActionChip(
                      avatar: const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.primary,
                        child: Text('U', style: TextStyle(fontSize: 10, color: Colors.white)),
                      ),
                      label: const Text('Unabia (Lead)'),
                      onPressed: () => _prefill('unabia.sahar@kfueit.edu.pk'),
                    ),
                    ActionChip(
                      avatar: const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.secondary,
                        child: Text('R', style: TextStyle(fontSize: 10, color: Colors.white)),
                      ),
                      label: const Text('Rabia (Co-Lead)'),
                      onPressed: () => _prefill('rabia.mushtaq@kfueit.edu.pk'),
                    ),
                    ActionChip(
                      avatar: const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.flowState,
                        child: Text('H', style: TextStyle(fontSize: 10, color: Colors.white)),
                      ),
                      label: const Text('Supervisor'),
                      onPressed: () => _prefill('humaira.anwer@kfueit.edu.pk'),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xxl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don't have an account?", style: theme.textTheme.bodyMedium),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
                      child: const Text('Register Here'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
