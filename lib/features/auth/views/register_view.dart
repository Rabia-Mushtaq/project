import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'Student / Researcher';
  bool _agreedToTerms = true;

  final List<String> _roles = [
    'Student / Researcher',
    'Faculty / Supervisor',
    'Cognitive Ergonomics Researcher',
    'Knowledge Worker',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleRegister() async {
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the biometric privacy terms.')),
      );
      return;
    }

    if (_formKey.currentState?.validate() ?? false) {
      final auth = context.read<AuthController>();
      final success = await auth.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        role: _selectedRole,
        studentId: _idController.text.trim().isNotEmpty ? _idController.text.trim() : null,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created successfully! Welcome to CogniVoice.')),
        );
        Navigator.pushReplacementNamed(context, AppRoutes.mainShell);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.screenPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Join CogniVoice',
                  style: theme.textTheme.displayMedium,
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'Set up your edge-computed cognitive load profile.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.xl),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'e.g. Unabia Sahar',
                  prefixIcon: Icons.person_outline,
                  validator: (v) => Validators.requiredField(v, 'Full name'),
                ),
                const SizedBox(height: AppDimensions.base),
                CustomTextField(
                  controller: _idController,
                  label: 'Student / Employee ID',
                  hint: 'e.g. Cosc232101011',
                  prefixIcon: Icons.badge_outlined,
                ),
                const SizedBox(height: AppDimensions.base),
                CustomTextField(
                  controller: _emailController,
                  label: 'Institutional Email',
                  hint: 'name@kfueit.edu.pk',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppDimensions.base),
                Text('User Role', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppDimensions.sm),
                DropdownButtonFormField<String>(
                  initialValue: _selectedRole,
                  items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRole = val);
                  },
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.school_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: AppDimensions.base),
                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Minimum 6 characters',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: AppDimensions.md),
                Row(
                  children: [
                    Checkbox(
                      value: _agreedToTerms,
                      activeColor: AppColors.primary,
                      onChanged: (val) => setState(() => _agreedToTerms = val ?? true),
                    ),
                    Expanded(
                      child: Text(
                        'I consent to on-device vocal biomarker feature extraction and raw audio deletion.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.lg),
                CustomButton(
                  label: 'Register Account',
                  isLoading: auth.isLoading,
                  icon: Icons.check_circle_outline,
                  onPressed: _handleRegister,
                ),
                const SizedBox(height: AppDimensions.base),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Already registered?', style: theme.textTheme.bodyMedium),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Sign In'),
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
