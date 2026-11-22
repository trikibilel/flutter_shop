/// Placeholder login page.
///
/// This temporary screen is reachable from the catalog.
/// Story 1.2 will replace this with the real login implementation.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/app_button.dart';
import '../../core/theme/app_tokens.dart';

/// Temporary login screen with a themed form layout using design tokens.
class LoginPlaceholderPage extends StatelessWidget {
  const LoginPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppTokens.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: AppTokens.spaceXl),
              Icon(
                Icons.lock_outline,
                size: 64,
                color: colors.primary,
              ),
              SizedBox(height: AppTokens.spaceLg),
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
              SizedBox(height: AppTokens.spaceXl),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              SizedBox(height: AppTokens.spaceMd),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter your password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                obscureText: true,
              ),
              SizedBox(height: AppTokens.spaceLg),
              AppButton(
                label: 'Sign In',
                onPressed: () {
                  // Placeholder — story 1.2 implements real auth
                },
                style: AppButtonStyle.primary,
                isFullWidth: true,
              ),
              SizedBox(height: AppTokens.spaceMd),
              AppButton(
                label: 'Forgot password?',
                onPressed: () {
                  // Placeholder — forgot password flow
                },
                style: AppButtonStyle.text,
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Don\'t have an account? ',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  AppButton(
                    label: 'Sign Up',
                    onPressed: () {
                      // Placeholder — sign up flow
                    },
                    style: AppButtonStyle.text,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}