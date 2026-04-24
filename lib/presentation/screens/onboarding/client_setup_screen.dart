// lib/presentation/screens/onboarding/client_setup_screen.dart
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

class ClientSetupScreen extends ConsumerStatefulWidget {
  const ClientSetupScreen({super.key});

  @override
  ConsumerState<ClientSetupScreen> createState() => _ClientSetupScreenState();
}

class _ClientSetupScreenState extends ConsumerState<ClientSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  DateTime? _birthDate;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _selectBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      helpText: '¿Cuándo es tu cumpleaños?',
      confirmText: 'Aceptar',
      cancelText: 'Cancelar',
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _birthDate == null) {
      if (_birthDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor, selecciona tu fecha de nacimiento'),
          ),
        );
      }
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authProvider).value;
      if (user == null) return;

      final data = {
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'birth_date': _birthDate!.toUtc().toIso8601String(),
        'display_name':
            '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}',
      };

      final error = await ref
          .read(authProvider.notifier)
          .updateUserProfile(uid: user.id, data: data);

      if (mounted) {
        if (error != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error)));
        } else {
          context.go('/main');
        }
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('🎁', style: TextStyle(fontSize: 48)),
                const Gap(16),
                Text(
                  '¡Casi listo!',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
                const Gap(8),
                Text(
                  'Completa tu perfil para empezar a ganar beneficios exclusivos.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const Gap(40),

                const _Label('¿Cómo te llamas?'),
                Row(
                  children: [
                    Expanded(
                      child: _PremiumField(
                        controller: _firstNameController,
                        label: 'Nombre',
                        icon: Icons.person_outline_rounded,
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Requerido' : null,
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: _PremiumField(
                        controller: _lastNameController,
                        label: 'Apellido',
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Requerido' : null,
                      ),
                    ),
                  ],
                ),
                const Gap(24),

                const _Label('Tu contacto'),
                _PremiumField(
                  controller: _phoneController,
                  label: 'Teléfono / WhatsApp',
                  icon: Icons.phone_android_rounded,
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      (v == null || v.length < 8) ? 'Teléfono inválido' : null,
                ),
                const Gap(24),

                const _Label('Fecha de nacimiento'),
                InkWell(
                  onTap: _selectBirthDate,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withAlpha(50),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: cs.outlineVariant.withAlpha(100),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.cake_rounded, color: cs.primary),
                        const Gap(16),
                        Text(
                          _birthDate == null
                              ? 'Seleccionar fecha'
                              : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: _birthDate == null
                                ? cs.outline
                                : cs.onSurface,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: cs.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const Gap(48),

                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 4,
                      shadowColor: cs.primary.withAlpha(100),
                    ),
                    child: _isSubmitting
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          )
                        : const Text(
                            '¡Comenzar mi aventura!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
                const Gap(24),
                Center(
                  child: TextButton(
                    onPressed: () => ref.read(authProvider.notifier).signOut(),
                    child: Text(
                      'Cerrar sesión',
                      style: TextStyle(
                        color: cs.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _PremiumField extends StatelessWidget {
  const _PremiumField({
    required this.controller,
    required this.label,
    this.icon,
    this.keyboardType,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: cs.primary) : null,
        filled: true,
        fillColor: cs.surfaceContainerHighest.withAlpha(50),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: cs.outlineVariant.withAlpha(100)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: cs.outlineVariant.withAlpha(100)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: cs.primary, width: 2),
        ),
      ),
    );
  }
}
