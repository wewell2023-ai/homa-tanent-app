import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_screen_shell.dart';
import '../widgets/social_auth_button.dart';

enum _RegistrationMethod { email, google, apple }

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = {};
  _RegistrationMethod? _activeMethod;

  bool get _isSubmitting => _activeMethod != null;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _begin(_RegistrationMethod method) {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _fieldErrors = {};
      _activeMethod = method;
    });
  }

  void _finish() {
    if (mounted) {
      setState(() => _activeMethod = null);
    }
  }

  void _showError(
    String message, [
    Map<String, List<String>> errors = const {},
  ]) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
      _fieldErrors = errors;
    });
  }

  Future<void> _submit() async {
    _begin(_RegistrationMethod.email);
    final error = await ref
        .read(authProvider.notifier)
        .register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          passwordConfirmation: _confirmPasswordController.text,
        );
    _finish();

    if (error != null) {
      _showError(error.message, error.fieldErrors);
    }
  }

  Future<void> _registerWithGoogle() async {
    _begin(_RegistrationMethod.google);
    final error = await ref.read(authProvider.notifier).registerWithGoogle();
    _finish();

    if (error != null) {
      _showError(error.message, error.fieldErrors);
    }
  }

  Future<void> _registerWithApple() async {
    _begin(_RegistrationMethod.apple);
    final error = await ref.read(authProvider.notifier).registerWithApple();
    _finish();

    if (error != null) {
      _showError(error.message, error.fieldErrors);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScreenShell(
      onBack: () => context.pop(),
      title: 'Create your account',
      subtitle:
          'Join your building securely and complete your resident setup in a few steps.',
      form: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SocialAuthButton(
            provider: SocialAuthProvider.google,
            label: 'Continue with Google',
            isLoading: _activeMethod == _RegistrationMethod.google,
            onPressed: _isSubmitting ? null : _registerWithGoogle,
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          SocialAuthButton(
            provider: SocialAuthProvider.apple,
            label: 'Continue with Apple',
            isLoading: _activeMethod == _RegistrationMethod.apple,
            onPressed: _isSubmitting ? null : _registerWithApple,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: AuthDivider(),
          ),
          AppTextField(
            controller: _nameController,
            label: 'Full name',
            textInputAction: TextInputAction.next,
            errorText: _fieldErrors['name']?.first,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _emailController,
            label: 'Email',
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            errorText: _fieldErrors['email']?.first,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _passwordController,
            label: 'Password',
            obscureText: true,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            errorText: _fieldErrors['password']?.first,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _confirmPasswordController,
            label: 'Confirm password',
            obscureText: true,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            errorText: _fieldErrors['password_confirmation']?.first,
            onSubmitted: (_) => _isSubmitting ? null : _submit(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AuthErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Create account',
            isLoading: _activeMethod == _RegistrationMethod.email,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
      footer: CupertinoButton(
        onPressed: _isSubmitting ? null : () => context.go(RoutePaths.login),
        child: Text.rich(
          TextSpan(
            text: 'Already have an account? ',
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
            children: [
              TextSpan(
                text: 'Sign in',
                style: AppTypography.body.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
