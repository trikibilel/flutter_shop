/// Login page for the Computer Shop app.
///
/// Implements email/password login with inline validation,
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

/// Login page with email and password fields.
class LoginPage extends StatefulWidget {
  /// Creates a [LoginPage].
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validates the form fields.
  ///
  /// Returns true if valid, false otherwise. Sets inline errors.
  bool _validateForm() {
    setState(() {
      _emailError = null;
      _passwordError = null;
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
    }

    return isValid;
  }

  /// Simple email validation regex.
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(email);
  }

  /// Handles the login submission.
  Future<void> _handleLogin() async {
    if (!_validateForm()) return;

    final authController = context.read<AuthController>();

    // Clear form-level error on new attempt
    setState(() {
      _formError = null;
    });

    await authController.signIn(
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

    // On success, navigation is handled by the router's redirect hook
    // which listens to AuthController authStateChanges via refreshListenable
    // No imperative navigation here to avoid double navigation
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Check for admin_required query parameter and show snackbar
    final uri = GoRouterState.of(context).uri;
    final adminRequired = uri.queryParameters['admin_required'];
    if (adminRequired == 'true') {
      // Use a post-frame callback to show snackbar after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Admin access required'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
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
                  Icons.login_outlined,
                  size: 64,
                  color: colors.primary,
                ),
                SizedBox(height: AppTokens.spaceMd),
                Text(
                  'Sign In',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppTokens.spaceSm),
                Text(
                  'Enter your credentials to access your account',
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
                    hintText: 'Enter your password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    errorText: _passwordError,
                  ),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  enabled: !context.watch<AuthController>().isLoading,
                  onFieldSubmitted: (_) {
                    if (_validateForm()) _handleLogin();
                  },
                ),
                SizedBox(height: AppTokens.spaceMd),

                // Forgot password placeholder
                Align(
                  alignment: Alignment.centerRight,
                  child: AppButton(
                    label: 'Forgot password?',
                    onPressed: () {
                      // Placeholder — password reset flow not in this story
                    },
                    style: AppButtonStyle.text,
                  ),
                ),
                SizedBox(height: AppTokens.spaceMd),

                // Form-level error (Firebase errors)
                if (_formError != null)
                  ErrorState(
                    message: _formError!,
                    onRetry: _handleLogin,
                  ),

                // Submit button
                Consumer<AuthController>(
                  builder: (context, controller, _) {
                    return AppButton(
                      label: 'Sign In',
                      onPressed: controller.isLoading ? null : _handleLogin,
                      style: AppButtonStyle.primary,
                      isFullWidth: true,
                      isLoading: controller.isLoading,
                    );
                  },
                ),

                const SizedBox(height: AppTokens.spaceLg),

                // Register link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    AppButton(
                      label: 'Sign Up',
                      onPressed: () => context.push(AppRoutes.register),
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