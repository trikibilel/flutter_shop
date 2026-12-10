/// Registration page for the Computer Shop app.
///
/// Implements email/password registration with inline validation,
/// loading state, and human-readable error messages.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/error_state.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/auth/auth_controller.dart';
import '../../routing/app_router.dart';

/// Registration page with email, password, and confirmation fields.
class RegisterPage extends StatefulWidget {
  /// Creates a [RegisterPage].
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _formError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// Validates the form fields.
  ///
  /// Returns true if valid, false otherwise. Sets inline errors.
  bool _validateForm() {
    setState(() {
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
      _formError = null;
    });

    bool isValid = true;

    // Email validation
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _emailError = 'Enter your email address';
      isValid = false;
    } else if (!_isValidEmail(email)) {
      _emailError = 'Enter a valid email address';
      isValid = false;
    }

    // Password validation
    final password = _passwordController.text;
    if (password.isEmpty) {
      _passwordError = 'Enter a password';
      isValid = false;
    } else if (password.length < 6) {
      _passwordError = 'Password must be at least 6 characters';
      isValid = false;
    }

    // Confirm password validation
    final confirm = _confirmController.text;
    if (confirm.isEmpty) {
      _confirmError = 'Confirm your password';
      isValid = false;
    } else if (confirm != password) {
      _confirmError = 'Passwords do not match';
      isValid = false;
    }

    return isValid;
  }

  /// Simple email validation regex.
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(email);
  }

  /// Handles the registration submission.
  Future<void> _handleRegister() async {
    if (!_validateForm()) return;

    final authController = context.read<AuthController>();

    // Clear form-level error on new attempt
    setState(() {
      _formError = null;
    });

    await authController.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      onError: (message) {
        if (mounted) {
          setState(() {
            _formError = message;
          });
        }
      },
    );

    // Navigation is handled by the auth controller via router
    // If we're still here, registration failed and error is shown
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              context.go(AppRoutes.catalog);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppTokens.spaceLg),
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                SizedBox(height: AppTokens.spaceLg),
                Icon(
                  Icons.person_add_outlined,
                  size: 64,
                  color: colors.primary,
                ),
                SizedBox(height: AppTokens.spaceMd),
                Text(
                  'Create Account',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppTokens.spaceSm),
                Text(
                  'Enter your details to get started',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppTokens.spaceLg),

                // Email field
                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    hintText: 'you@example.com',
                    prefixIcon: const Icon(Icons.email_outlined),
                    errorText: _emailError,
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  enabled: !context.watch<AuthController>().isLoading,
                ),
                SizedBox(height: AppTokens.spaceMd),

                // Password field
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'At least 6 characters',
                    prefixIcon: const Icon(Icons.lock_outline),
                    errorText: _passwordError,
                  ),
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  enabled: !context.watch<AuthController>().isLoading,
                ),
                SizedBox(height: AppTokens.spaceMd),

                // Confirm password field
                TextFormField(
                  controller: _confirmController,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Re-enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    errorText: _confirmError,
                  ),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  enabled: !context.watch<AuthController>().isLoading,
                  onFieldSubmitted: (_) {
                    if (_validateForm()) _handleRegister();
                  },
                ),
                SizedBox(height: AppTokens.spaceMd),

                // Form-level error (Firebase errors)
                if (_formError != null)
                  ErrorState(
                    message: _formError!,
                    onRetry: _handleRegister,
                  ),

                // Submit button
                Consumer<AuthController>(
                  builder: (context, controller, _) {
                    return AppButton(
                      label: 'Create Account',
                      onPressed: controller.isLoading ? null : _handleRegister,
                      style: AppButtonStyle.primary,
                      isFullWidth: true,
                      isLoading: controller.isLoading,
                    );
                  },
                ),

                const SizedBox(height: AppTokens.spaceLg),

                // Login link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    AppButton(
                      label: 'Sign In',
                      onPressed: () => context.push(AppRoutes.login),
                      style: AppButtonStyle.text,
                    ),
                  ],
                ),
                SizedBox(height: AppTokens.spaceLg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}