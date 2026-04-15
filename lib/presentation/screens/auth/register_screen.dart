// lib/presentation/screens/auth/register_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Registration screen with role selection (Commerce vs Client).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_up_use_case.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

/// New user registration screen with role selection.
class RegisterScreen extends ConsumerStatefulWidget {
  /// Creates [RegisterScreen].
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  UserRole _selectedRole = UserRole.client;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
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
        .signUp(
          SignUpParams(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            displayName: _nameController.text.trim(),
            role: _selectedRole,
          ),
        );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _errorMessage = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Cuenta'),
        leading: const BackButton(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('¿Cómo te registras?', style: textTheme.titleLarge),
                const Gap(4),
                Text(
                  'Selecciona tu tipo de cuenta.',
                  style: textTheme.bodyMedium,
                ),
                const Gap(20),

                // ── Role Selector ──────────────────────────────────────────
                Row(
                  children: [
                    _RoleTile(
                      icon: Icons.store_rounded,
                      label: 'Comercio',
                      subtitle: 'Crea programas de fidelidad',
                      selected: _selectedRole == UserRole.commerce,
                      onTap: () =>
                          setState(() => _selectedRole = UserRole.commerce),
                    ),
                    const Gap(12),
                    _RoleTile(
                      icon: Icons.person_rounded,
                      label: 'Cliente',
                      subtitle: 'Acumula y canjea puntos',
                      selected: _selectedRole == UserRole.client,
                      onTap: () =>
                          setState(() => _selectedRole = UserRole.client),
                    ),
                  ],
                ),
                const Gap(28),

                // ── Name ───────────────────────────────────────────────────
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Campo requerido'
                      : null,
                ),
                const Gap(16),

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
                    final passwordRegExp = RegExp(
                      r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d]{8,}$',
                    );
                    if (!passwordRegExp.hasMatch(v)) {
                      return 'Mínimo 8 caracteres, letras y números';
                    }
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

                // ── Submit ─────────────────────────────────────────────────
                _isLoading
                    ? const AppLoadingIndicator(height: 52)
                    : FilledButton(
                        onPressed: _submit,
                        child: const Text('Crear Cuenta'),
                      ),
                const Gap(32),

                // ── Social Login ───────────────────────────────────────────
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'O regístrate con',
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
                const Gap(16),
                Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('Ya tengo cuenta'),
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

// ── Role Selection Tile ────────────────────────────────────────────────────
class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
            color: selected
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerLow,
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 36,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const Gap(8),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: selected ? colorScheme.primary : colorScheme.onSurface,
                ),
              ),
              const Gap(4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
