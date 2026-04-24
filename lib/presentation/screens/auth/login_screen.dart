// lib/presentation/screens/auth/login_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Login screen with email/password form.
// Delegates auth logic entirely to [AuthNotifier] — zero business logic in UI.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

/// Email + password login screen.
class LoginScreen extends ConsumerStatefulWidget {
  /// Creates [LoginScreen].
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final error = await ref
        .read(authProvider.notifier)
        .signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = error;
    });
    // GoRouter redirect handles navigation to dashboard on success.
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Brand Logo ─────────────────────────────────────────────
                const Gap(16),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.loyalty_rounded,
                    size: 32,
                    color: AppColors.seed,
                  ),
                ),
                const Gap(32),
                Text('¡Bienvenido!', style: textTheme.headlineLarge),
                const Gap(8),
                Text(
                  'Inicia sesión en tu cuenta.',
                  style: textTheme.bodyMedium,
                ),
                const Gap(40),

                // ── Email ──────────────────────────────────────────────────
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Campo requerido';
                    final emailRegExp = RegExp(
                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                    );
                    if (!emailRegExp.hasMatch(v.trim())) {
                      return 'Email inválido';
                    }
                    return null;
                  },
                ),
                const Gap(16),

                // ── Password ───────────────────────────────────────────────
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Campo requerido';
                    if (v.length < 8) return 'Mínimo 8 caracteres';
                    return null;
                  },
                ),

                // ── Error Banner ───────────────────────────────────────────
                if (_errorMessage != null) ...[
                  const Gap(16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.onErrorContainer,
                          size: 20,
                        ),
                        const Gap(8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Gap(32),

                // ── Submit Button ──────────────────────────────────────────
                _isLoading
                    ? const AppLoadingIndicator(height: 52)
                    : FilledButton(
                        onPressed: _submit,
                        child: const Text('Iniciar Sesión'),
                      ),
                const Gap(16),
                OutlinedButton(
                  onPressed: () => context.push(AppRoutes.register),
                  child: const Text('Crear Cuenta'),
                ),
                const Gap(32),

                // ── Commerce Entry ───────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer.withAlpha(80),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colorScheme.secondaryContainer),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: colorScheme.primary,
                        ),
                      ),
                      const Gap(16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '¿Tienes un negocio?',
                              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Únete a FidelidApp',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () => context.push(AppRoutes.registerCommerce),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          // Force minimum width to 0 to prevent "infinite width" crash in Row
                          minimumSize: const Size(0, 40), 
                        ),
                        child: const Text('Registrar'),
                      ),
                    ],
                  ),
                ),
                const Gap(32),


                // ── Social Login ───────────────────────────────────────────
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'O continúa con',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.outline,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const Gap(24),
                Row(
                  children: [
                    _SocialButton(
                      icon: Icons.g_mobiledata_rounded,
                      label: 'Google',
                      onTap: () async {
                        setState(() => _isLoading = true);
                        final error = await ref
                            .read(authProvider.notifier)
                            .signInWithGoogle();
                        if (mounted) setState(() => _isLoading = false);
                        if (error != null) {
                          setState(() => _errorMessage = error);
                        }
                      },
                    ),
                    const Gap(12),
                    _SocialButton(
                      icon: Icons.apple_rounded,
                      label: 'Apple',
                      onTap: () async {
                        setState(() => _isLoading = true);
                        final error = await ref
                            .read(authProvider.notifier)
                            .signInWithApple();
                        if (mounted) setState(() => _isLoading = false);
                        if (error != null) {
                          setState(() => _errorMessage = error);
                        }
                      },
                    ),
                  ],
                ),
                const Gap(24),
                Center(
                  child: TextButton(
                    onPressed: () {
                      /* Password reset flow */
                    },
                    child: const Text('¿Olvidaste tu contraseña?'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 24),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
          side: BorderSide(color: colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
