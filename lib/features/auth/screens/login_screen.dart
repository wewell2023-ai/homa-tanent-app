import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/design_system.dart';
import '../../../routes/route_paths.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../models/apple_sign_in_result.dart';
import '../models/google_sign_in_result.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_screen_shell.dart';
import '../widgets/social_auth_button.dart';

enum _LoginMethod { email, google, apple }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = {};
  _LoginMethod? _activeMethod;

  bool get _isSubmitting => _activeMethod != null;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _begin(_LoginMethod method) {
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
    _begin(_LoginMethod.email);
    final error = await ref
        .read(authProvider.notifier)
        .login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    _finish();

    if (error != null) {
      _showError(error.message, error.fieldErrors);
    }
  }

  Future<void> _signInWithGoogle() async {
    _begin(_LoginMethod.google);
    final result = await ref.read(authProvider.notifier).signInWithGoogle();
    _finish();

    if (result case GoogleSignInFailure(:final error)) {
      _showError(error.message, error.fieldErrors);
    }
  }

  Future<void> _signInWithApple() async {
    _begin(_LoginMethod.apple);
    final result = await ref.read(authProvider.notifier).signInWithApple();
    _finish();

    if (result case AppleSignInFailure(:final error)) {
      _showError(error.message, error.fieldErrors);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScreenShell(
      title: 'Welcome home',
      subtitle:
          'Sign in to stay connected with your building, services, and community.',
      form: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SocialAuthButton(
            provider: SocialAuthProvider.google,
            label: 'Continue with Google',
            isLoading: _activeMethod == _LoginMethod.google,
            onPressed: _isSubmitting ? null : _signInWithGoogle,
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          SocialAuthButton(
            provider: SocialAuthProvider.apple,
            label: 'Continue with Apple',
            isLoading: _activeMethod == _LoginMethod.apple,
            onPressed: _isSubmitting ? null : _signInWithApple,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: AuthDivider(),
          ),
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
            textInputAction: TextInputAction.done,
            errorText: _fieldErrors['password']?.first,
            onSubmitted: (_) => _isSubmitting ? null : _submit(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AuthErrorBanner(message: _errorMessage!),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Sign in',
            isLoading: _activeMethod == _LoginMethod.email,
            onPressed: _isSubmitting ? null : _submit,
          ),
        ],
      ),
      footer: CupertinoButton(
        onPressed: _isSubmitting
            ? null
            : () => context.push(RoutePaths.register),
        child: Text.rich(
          TextSpan(
            text: 'New to Tricity? ',
            style: AppTypography.body.copyWith(color: AppColors.textSecondary),
            children: [
              TextSpan(
                text: 'Create an account',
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
