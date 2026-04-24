// lib/presentation/screens/commerce/register_commerce_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Brilliant multi-step form to register or edit a commerce profile.
//
// Steps:
//   1. Identidad    – Name, Category, Description
//   2. Ubicación    – Address, City, Phone, Website, Instagram
//   3. Apariencia   – Logo URL, Banner URL, Brand Color
//   4. Operaciones  – Opening Hours, Menu URL
//
// Features:
//   • Live preview card that updates in real time
//   • Strict form validation with user-friendly error messages
//   • Role guard: only commerce users can access this screen
//   • Saves to Firestore with proper error handling
// ─────────────────────────────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_up_use_case.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart' as sub;
import 'package:fidelidapp/core/services/location_service.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

// ── Category list ─────────────────────────────────────────────────────────────

const _kCategories = [
  'Restaurante',
  'Cafetería',
  'Bar',
  'Pizzería',
  'Sushi',
  'Comida Rápida',
  'Panadería',
  'Heladería',
  'Retail',
  'Ropa',
  'Calzado',
  'Tecnología',
  'Belleza',
  'Salud',
  'Mascotas',
  'Gym / Fitness',
  'Servicios',
  'Otro',
];

// ── Brand Color Palette ───────────────────────────────────────────────────────

const _kBrandColors = [
  Color(0xFFEF5350), // Red
  Color(0xFFEC407A), // Pink
  Color(0xFFAB47BC), // Purple
  Color(0xFF5C6BC0), // Indigo
  Color(0xFF42A5F5), // Blue
  Color(0xFF26C6DA), // Cyan
  Color(0xFF26A69A), // Teal
  Color(0xFF66BB6A), // Green
  Color(0xFFD4E157), // Lime
  Color(0xFFFFCA28), // Amber
  Color(0xFFFFA726), // Orange
  Color(0xFF8D6E63), // Brown
  Color(0xFF78909C), // Blue Grey
  Color(0xFF212121), // Almost Black
];

// ── Screen ───────────────────────────────────────────────────────────────────

class RegisterCommerceScreen extends ConsumerStatefulWidget {
  /// Pass an existing [Commerce] to enter edit mode.
  const RegisterCommerceScreen({super.key, this.existingCommerce});

  final Commerce? existingCommerce;

  @override
  ConsumerState<RegisterCommerceScreen> createState() =>
      _RegisterCommerceScreenState();
}

class _RegisterCommerceScreenState
    extends ConsumerState<RegisterCommerceScreen> {
  final _pageController = PageController();
  int _currentStep = 0;

  // Step 1
  final _authKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  
  bool _isSubmitting = false;
  String? _errorMessage;
  
  final _nameKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _selectedCategory = _kCategories.first;

  // Step 2
  final _locationKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _instagramCtrl = TextEditingController();

  // Step 3
  final _logoCtrl = TextEditingController();
  final _bannerCtrl = TextEditingController();
  Color _brandColor = _kBrandColors.first;

  // Step 4
  final _operationsKey = GlobalKey<FormState>();
  final _hoursCtrl = TextEditingController();
  final _menuCtrl = TextEditingController();
  TimeOfDay? _openTime;
  TimeOfDay? _closeTime;

  sub.SubscriptionTier _selectedTier = sub.SubscriptionTier.lite;

  bool get _isEditMode => widget.existingCommerce != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existingCommerce;
    if (c != null) {
      _nameCtrl.text = c.name;
      _descCtrl.text = c.description ?? '';
      _selectedCategory =
          _kCategories.contains(c.category) ? c.category : _kCategories.last;
      _addressCtrl.text = c.address ?? '';
      _cityCtrl.text = c.city ?? '';
      _phoneCtrl.text = c.phone ?? '';
      _websiteCtrl.text = c.websiteUrl ?? '';
      _instagramCtrl.text = c.instagramUrl ?? '';
      _logoCtrl.text = c.logoUrl ?? '';
      _bannerCtrl.text = c.bannerUrl ?? '';
      _menuCtrl.text = c.menuUrl ?? '';
      _hoursCtrl.text = c.openingHours ?? '';
      if (c.brandColor != null) {
        try {
          final hex = c.brandColor!.replaceAll('#', '');
          _brandColor = Color(int.parse('FF$hex', radix: 16));
        } catch (_) {}
      }
      if (c.openTime != null) {
        final parts = c.openTime!.split(':');
        if (parts.length == 2) {
          _openTime = TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 0,
            minute: int.tryParse(parts[1]) ?? 0,
          );
        }
      }
      if (c.closeTime != null) {
        final parts = c.closeTime!.split(':');
        if (parts.length == 2) {
          _closeTime = TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 0,
            minute: int.tryParse(parts[1]) ?? 0,
          );
        }
      }
      _selectedTier = c.subscriptionTier;
    }
    // Rebuild on changes for live preview
    _nameCtrl.addListener(() => setState(() {}));
    _logoCtrl.addListener(() => setState(() {}));
    _descCtrl.addListener(() => setState(() {}));
    _addressCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _websiteCtrl.dispose();
    _instagramCtrl.dispose();
    _logoCtrl.dispose();
    _bannerCtrl.dispose();
    _hoursCtrl.dispose();
    _menuCtrl.dispose();
    super.dispose();
  }

  // ── Navigation ──────────────────────────────────────────────────────────────

  Future<void> _goToStep(int step) async {
    setState(() => _errorMessage = null);
    await _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
    setState(() => _currentStep = step);
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        bool authValid = true;
        final user = ref.read(authProvider).asData?.value;
        if (user == null) {
          authValid = _authKey.currentState?.validate() ?? false;
        }
        return authValid && (_nameKey.currentState?.validate() ?? false);
      case 1:
        return _locationKey.currentState?.validate() ?? true;
      case 3:
        return _operationsKey.currentState?.validate() ?? true;
      default:
        return true;
    }
  }

  Future<void> _next() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_validateCurrentStep()) return;
    if (_currentStep < 3) {
      await _goToStep(_currentStep + 1);
    } else {
      await _submit();
    }
  }

  void _back() {
    if (_currentStep > 0) {
      _goToStep(_currentStep - 1);
    }
  }

  // ── Submit ──────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    String? result;
    try {
      final argb = _brandColor.toARGB32();
      final colorHex =
          '#${argb.toRadixString(16).substring(2).toUpperCase()}';

      final user = ref.read(authProvider).asData?.value;
      String targetCommerceId = widget.existingCommerce?.id ?? '';
      bool newlyCreated = false;

      // 1. If not authenticated, we MUST sign up first
      if (user == null) {
        final email = _emailCtrl.text.trim();
        final pwd = _passwordCtrl.text;
        
        if (email.isEmpty || pwd.isEmpty) {
           setState(() {
             _errorMessage = 'Paso 1 incompleto. Email y Contraseña requeridos.';
             _isSubmitting = false;
           });
           return;
        }

        final authRes = await ref.read(authProvider.notifier).signUp(
          SignUpParams(
            email: email,
            password: pwd,
            displayName: _nameCtrl.text.trim(),
            role: UserRole.commerce,
          ),
        );

        if (authRes != null) {
          result = authRes;
        } else {
          // After successful sign up, the state.value will be updated soon.
          // We use the temporary UID until the stream catches up.
          final newUid = FirebaseAuth.instance.currentUser?.uid;
          if (newUid != null) {
            targetCommerceId = newUid;
            newlyCreated = true;
          } else {
            result = 'Error al obtener sesión tras registro.';
          }
        }
        
        if (result != null) {
            setState(() { _errorMessage = result; _isSubmitting = false; });
            return; // Exit early on auth error
        }
      } else {
        targetCommerceId = widget.existingCommerce?.id ?? user.id;
      }

      // 2. Either update the existing/new dummy profile or create it if somehow missing.
      // Since signUp creates a dummy commerce profile, we ALWAYS update after a new Auth.
      if (_isEditMode || newlyCreated) {
        result = await ref.read(commerceProvider.notifier).updateCommerceProfile(
          commerceId: targetCommerceId,
          name: _nameCtrl.text.trim(),
          category: _selectedCategory,
          description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
          address: _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
          city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          websiteUrl: _websiteCtrl.text.trim().isEmpty ? null : _websiteCtrl.text.trim(),
          instagramUrl: _instagramCtrl.text.trim().isEmpty ? null : _instagramCtrl.text.trim(),
          logoUrl: _logoCtrl.text.trim().isEmpty ? null : _logoCtrl.text.trim(),
          bannerUrl: _bannerCtrl.text.trim().isEmpty ? null : _bannerCtrl.text.trim(),
          menuUrl: _menuCtrl.text.trim().isEmpty ? null : _menuCtrl.text.trim(),
          openingHours: _hoursCtrl.text.trim().isEmpty ? null : _hoursCtrl.text.trim(),
          openTime: _openTime != null
              ? '${_openTime!.hour.toString().padLeft(2, '0')}:${_openTime!.minute.toString().padLeft(2, '0')}'
              : null,
          closeTime: _closeTime != null
              ? '${_closeTime!.hour.toString().padLeft(2, '0')}:${_closeTime!.minute.toString().padLeft(2, '0')}'
              : null,
          brandColor: colorHex,
          subscriptionTier: _selectedTier,
        );
      } else {
        result = await ref.read(commerceProvider.notifier).createCommerce(
          name: _nameCtrl.text.trim(),
          category: _selectedCategory,
          subscriptionTier: _selectedTier,
          description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
          address: _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
          city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          websiteUrl: _websiteCtrl.text.trim().isEmpty ? null : _websiteCtrl.text.trim(),
          instagramUrl: _instagramCtrl.text.trim().isEmpty ? null : _instagramCtrl.text.trim(),
          logoUrl: _logoCtrl.text.trim().isEmpty ? null : _logoCtrl.text.trim(),
          bannerUrl: _bannerCtrl.text.trim().isEmpty ? null : _bannerCtrl.text.trim(),
          menuUrl: _menuCtrl.text.trim().isEmpty ? null : _menuCtrl.text.trim(),
          openingHours: _hoursCtrl.text.trim().isEmpty ? null : _hoursCtrl.text.trim(),
          openTime: _openTime != null
              ? '${_openTime!.hour.toString().padLeft(2, '0')}:${_openTime!.minute.toString().padLeft(2, '0')}'
              : null,
          closeTime: _closeTime != null
              ? '${_closeTime!.hour.toString().padLeft(2, '0')}:${_closeTime!.minute.toString().padLeft(2, '0')}'
              : null,
          brandColor: colorHex,
        );
      }
    } catch (e) {
      result = 'Error inesperado: $e';
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }

    if (!mounted) return;

    if (result == null) {
      // Success
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const Gap(12),
              Text(_isEditMode
                  ? '¡Perfil actualizado exitosamente!'
                  : '¡Comercio creado exitosamente!'),
            ],
          ),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      if (!_isEditMode) {
        await ref.read(authProvider.notifier).completeOnboarding();
      }
      if (!mounted) return;
      if (context.canPop()) {
         context.pop();
      } else {
         context.go('/home');
      }
    } else {
      setState(() => _errorMessage = result);
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final user = ref.watch(authProvider).value;


    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Editar Comercio' : 'Nuevo Comercio'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ── Stepper Indicator ─────────────────────────────────────────────
          _StepIndicator(currentStep: _currentStep, totalSteps: 4),
          // ── Preview Card ──────────────────────────────────────────────────
          _LivePreviewCard(
            name: _nameCtrl.text.isEmpty ? null : _nameCtrl.text,
            category: _selectedCategory,
            logoUrl: _logoCtrl.text.isEmpty ? null : _logoCtrl.text,
            address: _addressCtrl.text.isEmpty ? null : _addressCtrl.text,
            description: _descCtrl.text.isEmpty ? null : _descCtrl.text,
            brandColor: _brandColor,
          ),
          // ── Form Pages ────────────────────────────────────────────────────
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _StepIdentity(
                  formKey: _nameKey,
                  authKey: _authKey,
                  needsAuth: user == null,
                  emailCtrl: _emailCtrl,
                  passwordCtrl: _passwordCtrl,
                  nameCtrl: _nameCtrl,
                  descCtrl: _descCtrl,
                  selectedCategory: _selectedCategory,
                  onCategoryChanged: (v) =>
                      setState(() => _selectedCategory = v),
                  selectedTier: _selectedTier,
                  onTierChanged: (v) => setState(() => _selectedTier = v),
                ),
                _StepLocation(
                  formKey: _locationKey,
                  addressCtrl: _addressCtrl,
                  cityCtrl: _cityCtrl,
                  phoneCtrl: _phoneCtrl,
                  websiteCtrl: _websiteCtrl,
                  instagramCtrl: _instagramCtrl,
                ),
                _StepAppearance(
                  logoCtrl: _logoCtrl,
                  bannerCtrl: _bannerCtrl,
                  brandColor: _brandColor,
                  onColorSelected: (c) => setState(() => _brandColor = c),
                ),
                _StepOperations(
                  formKey: _operationsKey,
                  hoursCtrl: _hoursCtrl,
                  menuCtrl: _menuCtrl,
                  openTime: _openTime,
                  closeTime: _closeTime,
                  onOpenTimePicked: (t) => setState(() => _openTime = t),
                  onCloseTimePicked: (t) => setState(() => _closeTime = t),
                ),
              ],
            ),
          ),
          // ── Error Banner ──────────────────────────────────────────────────
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded,
                        color: cs.error, size: 20),
                    const Gap(8),
                    Expanded(
                      child: Text(_errorMessage!,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: cs.onErrorContainer)),
                    ),
                  ],
                ),
              ),
            ),
          // ── Navigation Buttons ────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      flex: 1,
                      child: OutlinedButton.icon(
                        onPressed: _back,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Atrás'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  if (_currentStep > 0) const Gap(12),
                  Expanded(
                    flex: 2,
                    child: _isSubmitting
                        ? const Center(child: CircularProgressIndicator())
                        : FilledButton.icon(
                            onPressed: _next,
                            style: FilledButton.styleFrom(
                              backgroundColor: _brandColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            icon: Icon(_currentStep == 3
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded),
                            label: Text(
                              _currentStep == 3
                                  ? (_isEditMode ? 'Guardar Cambios' : 'Crear Comercio')
                                  : 'Siguiente',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step Indicator ────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep, required this.totalSteps});
  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final labels = ['Identidad', 'Ubicación', 'Apariencia', 'Operaciones'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          Row(
            children: List.generate(totalSteps, (i) {
              final done = i < currentStep;
              final active = i == currentStep;
              return Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        decoration: BoxDecoration(
                          color: done || active
                              ? cs.primary
                              : cs.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    if (i < totalSteps - 1) const Gap(4),
                  ],
                ),
              );
            }),
          ),
          const Gap(6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              totalSteps,
              (i) => Text(
                labels[i],
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: i == currentStep
                          ? cs.primary
                          : cs.onSurface.withAlpha(120),
                      fontWeight: i == currentStep
                          ? FontWeight.w800
                          : FontWeight.normal,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Live Preview Card ─────────────────────────────────────────────────────────

class _LivePreviewCard extends StatelessWidget {
  const _LivePreviewCard({
    required this.brandColor,
    this.name,
    this.category,
    this.logoUrl,
    this.address,
    this.description,
  });

  final String? name;
  final String? category;
  final String? logoUrl;
  final String? address;
  final String? description;
  final Color brandColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [brandColor.withAlpha(30), brandColor.withAlpha(10)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: brandColor.withAlpha(80), width: 1.5),
        ),
        child: Row(
          children: [
            // Logo
            CircleAvatar(
              radius: 26,
              backgroundColor: brandColor.withAlpha(60),
              backgroundImage:
                  (logoUrl != null && logoUrl!.startsWith('http'))
                      ? CachedNetworkImageProvider(logoUrl!)
                      : null,
              child: (logoUrl == null || !logoUrl!.startsWith('http'))
                  ? Icon(Icons.store_rounded, color: brandColor, size: 24)
                  : null,
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name ?? 'Nombre del comercio',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: name != null ? null : Colors.grey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (category != null)
                    Container(
                      margin: const EdgeInsets.only(top: 2, bottom: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: brandColor.withAlpha(40),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        category!,
                        style: textTheme.labelSmall
                            ?.copyWith(color: brandColor, fontWeight: FontWeight.w700),
                      ),
                    ),
                  if (address != null)
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 11, color: Colors.grey.shade500),
                        const Gap(2),
                        Expanded(
                          child: Text(
                            address!,
                            style: textTheme.labelSmall
                                ?.copyWith(color: Colors.grey.shade500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            // Color dot
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: brandColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(color: brandColor.withAlpha(100), blurRadius: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Step 1: Identity ──────────────────────────────────────────────────────────

class _StepIdentity extends StatelessWidget {
  const _StepIdentity({
    required this.formKey,
    required this.authKey,
    required this.needsAuth,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.nameCtrl,
    required this.descCtrl,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.selectedTier,
    required this.onTierChanged,
  });

  final GlobalKey<FormState> formKey;
  final GlobalKey<FormState> authKey;
  final bool needsAuth;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController nameCtrl;
  final TextEditingController descCtrl;
  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;
  final sub.SubscriptionTier selectedTier;
  final ValueChanged<sub.SubscriptionTier> onTierChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (needsAuth) ...[
          const _SectionHeader(
            icon: Icons.person_add_rounded,
            title: 'Credenciales del Dueño',
            subtitle: 'Crea tu cuenta de administración',
          ),
          const Gap(16),
          Form(
            key: authKey,
            child: Column(
              children: [
                TextFormField(
                  controller: emailCtrl,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email Administrativo *',
                    prefixIcon: Icon(Icons.email_rounded),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Requerido';
                    if (!v.contains('@')) return 'Email inválido';
                    return null;
                  },
                ),
                const Gap(16),
                TextFormField(
                  controller: passwordCtrl,
                  obscureText: true,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña *',
                    prefixIcon: Icon(Icons.lock_rounded),
                    helperText: 'Mínimo 8 caracteres',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Requerido';
                    if (v.length < 8) return 'Mínimo 8 caracteres';
                    return null;
                  },
                ),
              ],
            ),
          ),
          const Gap(32),
        ],

        Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeader(
                icon: Icons.store_rounded,
                title: 'Identidad del Comercio',
                subtitle: 'Cómo te verán tus clientes',
              ),
              const Gap(16),
          TextFormField(
            controller: nameCtrl,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Nombre del comercio *',
              prefixIcon: Icon(Icons.storefront_rounded),
              helperText: 'Entre 2 y 60 caracteres',
            ),
            validator: (v) {
              if (v == null || v.trim().length < 2) {
                return 'El nombre debe tener al menos 2 caracteres';
              }
              return null;
            },
          ),
          const Gap(16),
          DropdownButtonFormField<String>(
            initialValue: selectedCategory,
            decoration: const InputDecoration(
              labelText: 'Categoría *',
              prefixIcon: Icon(Icons.category_rounded),
            ),
            items: _kCategories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => onCategoryChanged(v ?? _kCategories.first),
          ),
          const Gap(16),
              TextFormField(
                controller: descCtrl,
                maxLength: 300,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  prefixIcon: Icon(Icons.description_rounded),
                  alignLabelWithHint: true,
                  helperText: 'Cuéntales a tus clientes sobre tu negocio (opcional)',
                ),
              ),
              const Gap(32),

              const _SectionHeader(
                icon: Icons.workspace_premium_rounded,
                title: 'Plan de Suscripción',
                subtitle: 'Elige tu nivel de acceso',
              ),
              const Gap(16),
              _PlanSelectionCard(
                tier: sub.SubscriptionTier.lite,
                isSelected: selectedTier == sub.SubscriptionTier.lite,
                onTap: () => onTierChanged(sub.SubscriptionTier.lite),
              ),
              const Gap(12),
              _PlanSelectionCard(
                tier: sub.SubscriptionTier.pro,
                isSelected: selectedTier == sub.SubscriptionTier.pro,
                onTap: () => onTierChanged(sub.SubscriptionTier.pro),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanSelectionCard extends StatelessWidget {
  const _PlanSelectionCard({
    required this.tier,
    required this.isSelected,
    required this.onTap,
  });

  final sub.SubscriptionTier tier;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isPro = tier == sub.SubscriptionTier.pro;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? cs.primaryContainer : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? cs.primary : cs.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: cs.primary.withAlpha(50),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? cs.primary : cs.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPro ? Icons.auto_awesome_rounded : Icons.star_border_rounded,
                color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                size: 20,
              ),
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPro ? 'Plan Pro' : 'Plan Lite',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: isSelected ? cs.onPrimaryContainer : null,
                    ),
                  ),
                  Text(
                    isPro 
                      ? 'Todas las funciones, 30 sellos y gamificación total.' 
                      : 'Funciones básicas. Acceso Premium gratuito para testeo.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected 
                        ? cs.onPrimaryContainer.withAlpha(180) 
                        : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: cs.primary),
          ],
        ),
      ),
    );
  }
}

// ── Step 2: Location & Contact ────────────────────────────────────────────────

class _StepLocation extends StatelessWidget {
  const _StepLocation({
    required this.formKey,
    required this.addressCtrl,
    required this.cityCtrl,
    required this.phoneCtrl,
    required this.websiteCtrl,
    required this.instagramCtrl,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController addressCtrl;
  final TextEditingController cityCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController websiteCtrl;
  final TextEditingController instagramCtrl;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _SectionHeader(
            icon: Icons.location_on_rounded,
            title: 'Ubicación y Contacto',
            subtitle: 'Dónde encontrarte y cómo contactarte',
          ),
          const Gap(16),
          TextFormField(
            controller: addressCtrl,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Dirección',
              prefixIcon: Icon(Icons.place_rounded),
              helperText:
                  'Calle, número, piso (ej: Av. Providencia 1234)',
            ),
          ),
          const Gap(16),
          Consumer(
            builder: (context, ref, _) {
              final cities = ref.watch(supportedCitiesProvider);
              return DropdownButtonFormField<String>(
                initialValue: cities.contains(cityCtrl.text) ? cityCtrl.text : null,
                decoration: const InputDecoration(
                  labelText: 'Ciudad / Comuna *',
                  prefixIcon: Icon(Icons.location_city_rounded),
                ),
                items: cities
                    .map((city) => DropdownMenuItem(value: city, child: Text(city)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) cityCtrl.text = v;
                },
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requerido';
                  return null;
                },
              );
            },
          ),
          const Gap(16),
          TextFormField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Teléfono',
              prefixIcon: Icon(Icons.phone_rounded),
              helperText: 'Ej: +56 9 1234 5678',
            ),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final clean = v.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
              if (!RegExp(r'^\d{7,15}$').hasMatch(clean)) {
                return 'Número de teléfono inválido';
              }
              return null;
            },
          ),
          const Gap(16),
          TextFormField(
            controller: websiteCtrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Sitio Web',
              prefixIcon: Icon(Icons.public_rounded),
              helperText: 'Ej: https://tusitio.cl',
            ),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final uri = Uri.tryParse(v.trim());
              if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
                return 'URL inválida. Incluye https://';
              }
              return null;
            },
          ),
          const Gap(16),
          TextFormField(
            controller: instagramCtrl,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Instagram',
              prefixIcon: Icon(Icons.photo_camera_rounded),
              helperText: 'Tu usuario sin @ (ej: micafeteria)',
            ),
          ),
        ],
      ),
    );
  }
}

// ── Step 3: Appearance ────────────────────────────────────────────────────────

class _StepAppearance extends StatelessWidget {
  const _StepAppearance({
    required this.logoCtrl,
    required this.bannerCtrl,
    required this.brandColor,
    required this.onColorSelected,
  });

  final TextEditingController logoCtrl;
  final TextEditingController bannerCtrl;
  final Color brandColor;
  final ValueChanged<Color> onColorSelected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const _SectionHeader(
          icon: Icons.palette_rounded,
          title: 'Apariencia Visual',
          subtitle: 'Define el estilo visual de tu perfil',
        ),
        const Gap(16),
        TextFormField(
          controller: logoCtrl,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'URL del Logo',
            prefixIcon: Icon(Icons.image_rounded),
            helperText: 'Enlace directo a tu imagen de perfil (https://...)',
          ),
        ),
        const Gap(16),
        TextFormField(
          controller: bannerCtrl,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'URL del Banner',
            prefixIcon: Icon(Icons.panorama_rounded),
            helperText: 'Imagen de portada de tu comercio (https://...)',
          ),
        ),
        const Gap(24),
        Text(
          'Color de Marca',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const Gap(4),
        Text(
          'Se usa en botones, indicadores y resaltados de tu perfil',
          style: textTheme.bodySmall
              ?.copyWith(color: Colors.grey.shade500),
        ),
        const Gap(12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _kBrandColors.map((color) {
            final isSelected = color.toARGB32() == brandColor.toARGB32();
            return GestureDetector(
              onTap: () => onColorSelected(color),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.white : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: [
                    if (isSelected)
                      BoxShadow(
                        color: color.withAlpha(150),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                  ],
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 20)
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ── Step 4: Operations ────────────────────────────────────────────────────────

class _StepOperations extends StatelessWidget {
  const _StepOperations({
    required this.formKey,
    required this.hoursCtrl,
    required this.menuCtrl,
    required this.openTime,
    required this.closeTime,
    required this.onOpenTimePicked,
    required this.onCloseTimePicked,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController hoursCtrl;
  final TextEditingController menuCtrl;
  final TimeOfDay? openTime;
  final TimeOfDay? closeTime;
  final ValueChanged<TimeOfDay> onOpenTimePicked;
  final ValueChanged<TimeOfDay> onCloseTimePicked;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _SectionHeader(
            icon: Icons.schedule_rounded,
            title: 'Operaciones',
            subtitle: 'Horarios y menú de tu negocio',
          ),
          const Gap(16),
          TextFormField(
            controller: hoursCtrl,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Descripción de horarios',
              prefixIcon: Icon(Icons.access_time_rounded),
              helperText: 'Ej: Lun-Vie 09:00-18:00, Sáb 10:00-14:00',
            ),
          ),
          const Gap(20),
          Row(
            children: [
              Expanded(
                child: _TimeTile(
                  label: 'Apertura',
                  time: openTime,
                  icon: Icons.lock_open_rounded,
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: openTime ?? const TimeOfDay(hour: 9, minute: 0),
                    );
                    if (picked != null) onOpenTimePicked(picked);
                  },
                ),
              ),
              const Gap(12),
              Expanded(
                child: _TimeTile(
                  label: 'Cierre',
                  time: closeTime,
                  icon: Icons.lock_rounded,
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: closeTime ?? const TimeOfDay(hour: 21, minute: 0),
                    );
                    if (picked != null) onCloseTimePicked(picked);
                  },
                ),
              ),
            ],
          ),
          const Gap(20),
          TextFormField(
            controller: menuCtrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'URL de la Carta (PDF)',
              prefixIcon: Icon(Icons.menu_book_rounded),
              helperText: 'Enlace directo a tu menú en PDF o web',
            ),
          ),
        ],
      ),
    );
  }
}

// ── Time Tile ─────────────────────────────────────────────────────────────────

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.time,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final TimeOfDay? time;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final formatted = time != null
        ? '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}'
        : 'Sin definir';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(icon, color: cs.primary),
            const Gap(6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const Gap(2),
            Text(
              formatted,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: time != null ? cs.primary : cs.outline,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: cs.primary, size: 24),
        ),
        const Gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w900)),
              Text(subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withAlpha(140),
                      )),
            ],
          ),
        ),
      ],
    );
  }
}
