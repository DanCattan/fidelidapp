// lib/presentation/screens/commerce/register_commerce_screen.dart
import 'package:fidelidapp/core/utils/ui_helpers.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_up_use_case.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/widgets/commerce_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

/// Cooldown options: label → minutes
const _kCooldownOptions = {
  'Sin límite': 0,
  '1 hora': 60,
  '2 horas': 120,
  '4 horas': 240,
  '8 horas': 480,
  '12 horas': 720,
  '24 horas': 1440,
  '1 semana': 10080,
};

const _kDaysOptions = [1, 2, 3, 5, 7, 10, 14, 21, 30, 60, 90, 180, 365];

const _kCities = [
  'Santiago',
  'Valparaíso',
  'Concepción',
  'La Serena',
  'Antofagasta',
  'Temuco',
  'Rancagua',
  'Talca',
  'Arica',
  'Iquique',
  'Puerto Montt',
  'Valdivia',
  'Osorno',
  'Copiapó',
  'Punta Arenas',
];

const _kCategories = [
  'Restaurante',
  'Cafetería',
  'Tienda de Ropa',
  'Belleza y Salud',
  'Tecnología',
  'Servicios',
  'Hogar',
  'Otro'
];

const _kBrandColors = [
  Color(0xFFE63946),
  Color(0xFFF4A261),
  Color(0xFF2A9D8F),
  Color(0xFF264653),
  Color(0xFF8338EC),
  Color(0xFFFF006E),
  Color(0xFF3A86FF),
  Color(0xFF000000),
];

class RegisterCommerceScreen extends ConsumerStatefulWidget {
  const RegisterCommerceScreen({super.key, this.commerceToEdit});

  final Commerce? commerceToEdit;

  @override
  ConsumerState<RegisterCommerceScreen> createState() => _RegisterCommerceScreenState();
}

class _RegisterCommerceScreenState extends ConsumerState<RegisterCommerceScreen> {
  bool _isSubmitting = false;
  String? _errorMessage;

  // Form Keys
  final _authKey = GlobalKey<FormState>();
  final _identityKey = GlobalKey<FormState>();
  final _locationKey = GlobalKey<FormState>();

  // Controllers
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _logoCtrl = TextEditingController();
  final _bannerCtrl = TextEditingController();
  final _scheduleDescCtrl = TextEditingController();
  final _menuCtrl = TextEditingController();
  final _instaCtrl = TextEditingController();
  final _webCtrl = TextEditingController();
  bool _acceptsDonations = false;
  int _cooldownMinutes = 60;
  int _streakTimeoutDays = 3;
  int _tierTimeoutDays = 30;

  String _selectedCategory = _kCategories.first;
  String? _selectedCity;
  Color _brandColor = _kBrandColors.first;

  bool get _isEditMode => widget.commerceToEdit != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final c = widget.commerceToEdit!;
      _nameCtrl.text = c.name;
      _descCtrl.text = c.description ?? '';
      _selectedCategory = _kCategories.contains(c.category) ? c.category : 'Otro';
      _addressCtrl.text = c.address ?? '';
      _phoneCtrl.text = c.phone ?? '';
      _logoCtrl.text = c.logoUrl ?? '';
      _bannerCtrl.text = c.bannerUrl ?? '';
      _scheduleDescCtrl.text = c.openingHours ?? '';
      _menuCtrl.text = c.menuUrl ?? '';
      _instaCtrl.text = c.instagramUrl ?? '';
      _webCtrl.text = c.websiteUrl ?? '';
      _acceptsDonations = c.acceptsDonations;
      _cooldownMinutes = c.cooldownMinutes;
      _streakTimeoutDays = c.streakTimeoutDays;
      _tierTimeoutDays = c.tierTimeoutDays;
      
      if (_kCities.contains(c.city)) {
        _selectedCity = c.city;
      }
      
      if (c.brandColor != null) {
        _brandColor = UiHelpers.getColorFromHex(c.brandColor!);
      }
    }

    // Listeners for live preview
    _nameCtrl.addListener(() => setState(() {}));
    _descCtrl.addListener(() => setState(() {}));
    _logoCtrl.addListener(() => setState(() {}));
    _bannerCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _logoCtrl.dispose();
    _bannerCtrl.dispose();
    _scheduleDescCtrl.dispose();
    _menuCtrl.dispose();
    _instaCtrl.dispose();
    _webCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      bool isAuthValid = true;
      final isNewUser = ref.read(authProvider).asData?.value == null && !_isEditMode;
      
      if (isNewUser) {
        isAuthValid = _authKey.currentState?.validate() ?? false;
      }
      
      final isIdentityValid = _identityKey.currentState?.validate() ?? false;
      final isLocationValid = _locationKey.currentState?.validate() ?? false;

      if (!isIdentityValid || !isLocationValid || (isNewUser && !isAuthValid) || _selectedCity == null) {
        setState(() {
          if (_selectedCity == null) {
            _errorMessage = 'Por favor selecciona una ciudad.';
          } else {
            _errorMessage = 'Por favor revisa los campos en rojo.';
          }
          _isSubmitting = false;
        });
        return;
      }

      if (isNewUser) {
        final error = await ref.read(authProvider.notifier).signUp(
          SignUpParams(
            email: _emailCtrl.text.trim(),
            password: _passCtrl.text.trim(),
            displayName: _nameCtrl.text.trim(),
            role: UserRole.commerce,
          ),
        );

        if (error != null) {
          setState(() {
            _errorMessage = error;
            _isSubmitting = false;
          });
          return;
        }
        
        await Future.delayed(const Duration(milliseconds: 500));
      }

      final colorHex = '#${_brandColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
      
      if (_isEditMode) {
        await ref.read(commerceProvider.notifier).updateCommerceProfile(
          commerceId: widget.commerceToEdit!.id,
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          category: _selectedCategory,
          address: _addressCtrl.text.trim(),
          city: _selectedCity!,
          phone: _phoneCtrl.text.trim(),
          logoUrl: _logoCtrl.text.trim(),
          bannerUrl: _bannerCtrl.text.trim(),
          brandColor: colorHex,
          openingHours: _scheduleDescCtrl.text.trim(),
          menuUrl: _menuCtrl.text.trim(),
          instagramUrl: _instaCtrl.text.trim(),
          websiteUrl: _webCtrl.text.trim(),
          acceptsDonations: _acceptsDonations,
          cooldownMinutes: _cooldownMinutes,
          streakTimeoutDays: _streakTimeoutDays,
          tierTimeoutDays: _tierTimeoutDays,
        );
      } else {
        final userId = ref.read(authProvider).value?.id;
        await ref.read(commerceProvider.notifier).createCommerce(
          id: userId,
          name: _nameCtrl.text.trim(),
          category: _selectedCategory,
          description: _descCtrl.text.trim(),
          city: _selectedCity!,
          address: _addressCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          brandColor: colorHex,
          logoUrl: _logoCtrl.text.trim(),
          bannerUrl: _bannerCtrl.text.trim(),
          openingHours: _scheduleDescCtrl.text.trim(),
          menuUrl: _menuCtrl.text.trim(),
          instagramUrl: _instaCtrl.text.trim(),
          websiteUrl: _webCtrl.text.trim(),
          acceptsDonations: _acceptsDonations,
          cooldownMinutes: _cooldownMinutes,
          streakTimeoutDays: _streakTimeoutDays,
          tierTimeoutDays: _tierTimeoutDays,
        );
      }
      await Future.delayed(const Duration(milliseconds: 500));
    } on Exception catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.toString());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
        if (_errorMessage == null) {
          if (_isEditMode) {
            context.pop();
          } else {
            context.go('/main');
          }
        }
      }
    }
  }

  // ── UI Components ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final authState = ref.watch(authProvider);

    if (authState.isLoading) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colorScheme.surface, colorScheme.surfaceContainerHighest.withAlpha(100)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (authState.hasError) {
      return Scaffold(body: Center(child: Text('Error de Auth: ${authState.error}')));
    }

    final isNewUser = authState.asData?.value == null && !_isEditMode;

    final previewCommerce = Commerce(
      id: 'preview',
      name: _nameCtrl.text.isEmpty ? 'Mi Comercio' : _nameCtrl.text,
      description: _descCtrl.text.isEmpty ? 'Descripción de mi comercio...' : _descCtrl.text,
      category: _selectedCategory,
      city: _selectedCity ?? 'Mi Ciudad',
      address: _addressCtrl.text.isEmpty ? 'Mi Dirección' : _addressCtrl.text,
      logoUrl: _logoCtrl.text.isEmpty ? null : _logoCtrl.text,
      bannerUrl: _bannerCtrl.text.isEmpty ? null : _bannerCtrl.text,
      brandColor: '#${_brandColor.toARGB32().toRadixString(16).substring(2)}',
      ownerId: authState.value?.id ?? 'preview_owner',
      openingHours: _scheduleDescCtrl.text.isEmpty ? 'Abierto hoy' : _scheduleDescCtrl.text,
      subscriptionStatus: SubscriptionStatus.active,
      subscriptionTier: SubscriptionTier.pro,
      subscriptionExpiry: DateTime.now().add(const Duration(days: 365)),
      createdAt: DateTime.now(),
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(_isEditMode ? 'Editar Comercio' : 'Únete a FidelidApp', style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colorScheme.surface, colorScheme.surfaceContainerHighest.withAlpha(120)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: Text(
                          'VISTA PREVIA',
                          style: TextStyle(fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 2, fontSize: 13),
                        ),
                      ),
                      const Gap(16),
                      CommerceCard(commerce: previewCommerce, useHero: false),
                      const Gap(40),

                      // PASO 1: IDENTIDAD
                      _FormCard(
                        title: 'Identidad del Negocio',
                        icon: Icons.storefront_rounded,
                        children: [
                          if (isNewUser) ...[
                            Form(
                              key: _authKey,
                              child: Column(
                                children: [
                                  _GlassTextField(
                                    controller: _emailCtrl, 
                                    label: 'Email de Acceso', 
                                    icon: Icons.alternate_email_rounded,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) {
                                      if (v == null || v.isEmpty) return 'Requerido';
                                      if (!v.contains('@')) return 'Email inválido';
                                      return null;
                                    },
                                  ),
                                  const Gap(16),
                                  _GlassTextField(
                                    controller: _passCtrl, 
                                    label: 'Contraseña segura', 
                                    icon: Icons.lock_rounded, 
                                    obscureText: true,
                                    validator: (v) {
                                      if (v == null || v.isEmpty) return 'Requerida';
                                      if (v.length < 6) return 'Mín. 6 caracteres';
                                      return null;
                                    },
                                  ),
                                  const Gap(24),
                                  const Divider(height: 1),
                                  const Gap(24),
                                ],
                              ),
                            ),
                          ],
                          Form(
                            key: _identityKey,
                            child: Column(
                              children: [
                                _GlassTextField(
                                  controller: _nameCtrl, 
                                  label: 'Nombre Comercial', 
                                  icon: Icons.badge_rounded, 
                                  validator: (v) => v == null || v.isEmpty ? '¿Cómo se llama tu negocio?' : null,
                                ),
                                const Gap(16),
                                _GlassDropdown<String>(
                                  initialValue: _selectedCategory,
                                  label: 'Categoría',
                                  icon: Icons.category_rounded,
                                  items: _kCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                                  onChanged: (v) => setState(() => _selectedCategory = v!),
                                ),
                                const Gap(16),
                                _GlassTextField(
                                  controller: _descCtrl, 
                                  label: 'Descripción (Atrae clientes)', 
                                  icon: Icons.description_rounded, 
                                  maxLines: 2, 
                                  validator: (v) => v == null || v.isEmpty ? 'Escribe algo sobre tu negocio' : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Gap(24),

                      // PASO 2: UBICACIÓN
                      _FormCard(
                        title: 'Ubicación y Contacto',
                        icon: Icons.location_on_rounded,
                        children: [
                          Form(
                            key: _locationKey,
                            child: Column(
                              children: [
                                _GlassDropdown<String>(
                                  initialValue: _selectedCity,
                                  label: 'Ciudad',
                                  hint: 'Selecciona una ciudad',
                                  icon: Icons.location_city_rounded,
                                  items: _kCities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                                  onChanged: (v) => setState(() => _selectedCity = v!),
                                ),
                                const Gap(16),
                                _GlassTextField(
                                  controller: _addressCtrl, 
                                  label: 'Dirección Exacta', 
                                  icon: Icons.place_rounded,
                                  validator: (v) => v == null || v.isEmpty ? 'Necesitamos tu dirección' : null,
                                ),
                                const Gap(16),
                                _GlassTextField(
                                  controller: _phoneCtrl, 
                                  label: 'Teléfono / WhatsApp', 
                                  icon: Icons.phone_rounded, 
                                  keyboardType: TextInputType.phone,
                                  validator: (v) => v == null || v.isEmpty ? 'Requerido para contacto' : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Gap(24),

                      // PASO 3: DISEÑO
                      _FormCard(
                        title: 'Imagen de Marca',
                        icon: Icons.palette_rounded,
                        children: [
                          _GlassTextField(
                            controller: _logoCtrl, 
                            label: 'URL del Logo', 
                            icon: Icons.image_rounded,
                            hint: 'https://...',
                          ),
                          const Gap(16),
                          _GlassTextField(
                            controller: _bannerCtrl, 
                            label: 'URL del Banner', 
                            icon: Icons.add_photo_alternate_rounded,
                            hint: 'https://...',
                          ),
                          const Gap(32),
                          const Text('Color Principal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: -0.3)),
                          const Gap(16),
                          SizedBox(
                            height: 60,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              children: _kBrandColors.map((color) {
                                final isSelected = _brandColor == color;
                                return GestureDetector(
                                  onTap: () => setState(() => _brandColor = color),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOutCubic,
                                    width: isSelected ? 60 : 45,
                                    margin: const EdgeInsets.only(right: 16),
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: isSelected ? Colors.white : Colors.transparent, width: 3),
                                      boxShadow: isSelected ? [BoxShadow(color: color.withAlpha(150), blurRadius: 15, spreadRadius: 2, offset: const Offset(0, 5))] : [],
                                    ),
                                    child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 28) : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                      const Gap(24),

                      // PASO 4: OPERACIONES
                      _FormCard(
                        title: 'Operaciones',
                        icon: Icons.access_time_rounded,
                        children: [
                          _GlassTextField(
                            controller: _scheduleDescCtrl, 
                            label: 'Horarios', 
                            icon: Icons.calendar_today_rounded,
                            hint: 'Ej: Lun-Vie 9:00 a 18:00',
                          ),
                          const Gap(16),
                          _GlassTextField(
                            controller: _menuCtrl, 
                            label: 'URL de tu Menú / Catálogo', 
                            icon: Icons.menu_book_rounded,
                            hint: 'https://...',
                          ),
                          const Gap(16),
                          _GlassTextField(
                            controller: _instaCtrl, 
                            label: 'Instagram (Usuario)', 
                            icon: Icons.camera_alt_rounded,
                            hint: '@usuario',
                          ),
                          const Gap(16),
                          _GlassTextField(
                            controller: _webCtrl, 
                            label: 'Sitio Web', 
                            icon: Icons.language_rounded,
                            hint: 'https://www.tusitio.com',
                          ),
                          const Gap(24),
                          SwitchListTile(
                            title: const Text('Aceptar Donaciones', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('Permite que los clientes donen sus premios.'),
                            value: _acceptsDonations,
                            onChanged: (v) => setState(() => _acceptsDonations = v),
                            activeThumbColor: colorScheme.primary,
                            contentPadding: EdgeInsets.zero,
                          ),
                          const Gap(24),
                          const Text('Frecuencia de Canje', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: -0.3)),
                          const Gap(4),
                          Text(
                            'Tiempo mínimo entre canjes de un mismo cliente.',
                            style: TextStyle(color: colorScheme.outline, fontSize: 13),
                          ),
                          const Gap(12),
                          DropdownButtonFormField<int>(
                            initialValue: _kCooldownOptions.values.contains(_cooldownMinutes) ? _cooldownMinutes : 60,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.timer_rounded),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest.withAlpha(80),
                            ),
                            items: _kCooldownOptions.entries.map((e) => DropdownMenuItem(
                              value: e.value,
                              child: Text(e.key),
                            )).toList(),
                            onChanged: (v) => setState(() => _cooldownMinutes = v ?? 60),
                          ),
                          const Gap(24),
                          const Text('Pérdida de Racha', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: -0.3)),
                          const Gap(4),
                          Text(
                            'Días de inactividad antes de resetear la racha del cliente a cero.',
                            style: TextStyle(color: colorScheme.outline, fontSize: 13),
                          ),
                          const Gap(12),
                          DropdownButtonFormField<int>(
                            initialValue: _kDaysOptions.contains(_streakTimeoutDays) ? _streakTimeoutDays : 3,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.local_fire_department_rounded, color: Colors.orange),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest.withAlpha(80),
                            ),
                            items: _kDaysOptions.map((d) => DropdownMenuItem(
                              value: d,
                              child: Text('$d ${d == 1 ? "día" : "días"}'),
                            )).toList(),
                            onChanged: (v) => setState(() => _streakTimeoutDays = v ?? 3),
                          ),
                          const Gap(24),
                          const Text('Suspensión de Beneficios', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: -0.3)),
                          const Gap(4),
                          Text(
                            'Días de inactividad antes de congelar las ventajas VIP del cliente.',
                            style: TextStyle(color: colorScheme.outline, fontSize: 13),
                          ),
                          const Gap(12),
                          DropdownButtonFormField<int>(
                            initialValue: _kDaysOptions.contains(_tierTimeoutDays) ? _tierTimeoutDays : 30,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.ac_unit_rounded, color: Colors.lightBlue),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest.withAlpha(80),
                            ),
                            items: _kDaysOptions.map((d) => DropdownMenuItem(
                              value: d,
                              child: Text('$d ${d == 1 ? "día" : "días"}'),
                            )).toList(),
                            onChanged: (v) => setState(() => _tierTimeoutDays = v ?? 30),
                          ),
                        ],
                      ),
                      const Gap(40),
                    ],
                  ),
                ),
              ),

              // STICKY BOTTOM BAR FOR BUTTON
              Container(
                padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(color: colorScheme.shadow.withAlpha(20), blurRadius: 30, offset: const Offset(0, -10)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colorScheme.error.withAlpha(100)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline_rounded, color: colorScheme.error, size: 20),
                            const Gap(12),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(color: colorScheme.error, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(16),
                    ],
                    SizedBox(
                      height: 58,
                      child: FilledButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting 
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) 
                            : const Icon(Icons.rocket_launch_rounded),
                        label: Text(_isSubmitting ? 'Preparando tu negocio...' : (_isEditMode ? 'Guardar Cambios' : 'Registrar Comercio'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          backgroundColor: colorScheme.primary,
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.title, required this.icon, required this.children});
  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.shadow.withAlpha(10), blurRadius: 25, spreadRadius: -5, offset: const Offset(0, 10)),
          BoxShadow(color: Theme.of(context).colorScheme.primary.withAlpha(5), blurRadius: 10, spreadRadius: 2, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withAlpha(150),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
              ),
              const Gap(16),
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19, letterSpacing: -0.5))),
            ],
          ),
          const Gap(28),
          ...children,
        ],
      ),
    );
  }
}

class _GlassTextField extends StatelessWidget {
  const _GlassTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.hint,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      style: const TextStyle(fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: colorScheme.onSurface.withAlpha(100)),
        prefixIcon: Icon(icon, color: colorScheme.primary.withAlpha(180)),
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest.withAlpha(200),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: colorScheme.primary.withAlpha(150), width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: colorScheme.error.withAlpha(150), width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: colorScheme.error, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
    );
  }
}

class _GlassDropdown<T> extends StatelessWidget {
  const _GlassDropdown({
    super.key,
    required this.initialValue,
    required this.items,
    required this.onChanged,
    required this.label,
    required this.icon,
    this.hint,
  });

  final T? initialValue;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String label;
  final IconData icon;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DropdownButtonFormField<T>(
      initialValue: initialValue,
      items: items,
      onChanged: onChanged,
      validator: (v) => v == null ? 'Selección obligatoria' : null,
      icon: Icon(Icons.expand_more_rounded, color: colorScheme.primary.withAlpha(150)),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: colorScheme.primary.withAlpha(180)),
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest.withAlpha(200),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: colorScheme.primary.withAlpha(150), width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: colorScheme.error.withAlpha(150), width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: colorScheme.error, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
    );
  }
}
