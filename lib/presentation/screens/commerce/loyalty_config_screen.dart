// lib/presentation/screens/commerce/create_program_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Screen for commerce owners to create a new loyalty program.
// Calls CreateLoyaltyProgramUseCase via Riverpod on submit.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/card_customization.dart';
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';
import 'package:fidelidapp/domain/use_cases/commerce/create_loyalty_program_use_case.dart';
import 'package:fidelidapp/domain/use_cases/commerce/update_loyalty_program_use_case.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:fidelidapp/presentation/widgets/commerce/animated_stamp_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

/// Form screen to edit an existing loyalty program.
class LoyaltyConfigScreen extends ConsumerStatefulWidget {
  /// Creates [LoyaltyConfigScreen].
  const LoyaltyConfigScreen({super.key, required this.program});

  final LoyaltyProgram program;

  @override
  ConsumerState<LoyaltyConfigScreen> createState() => _LoyaltyConfigScreenState();
}

class _LoyaltyConfigScreenState extends ConsumerState<LoyaltyConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ptsCtrl = TextEditingController(text: '1');

  // Custom Rewards List
  final List<_RewardFormData> _rewards = [];

  // New configuration controllers/state
  final _stampAmountCtrl = TextEditingController(text: '10');
  Color _selectedColor = Colors.blue;
  String _selectedIcon = 'star';
  bool _holographicEnabled = false;
  String _auraStyle = 'solar';
  final _customStampUrlCtrl = TextEditingController();

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _error;

  double _rewardPerStamp = 50;
  double _rewardPerPrize = 200;

  final List<Color> _brandColors = const [
    Colors.blue,
    Colors.red,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.brown,
  ];

  final Map<String, IconData> _stampIcons = const {
    'star': Icons.star_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'ramen_dining': Icons.ramen_dining_rounded,
    'icecream': Icons.icecream_rounded,
    'checkroom': Icons.checkroom_rounded,
    'sports_bar': Icons.sports_bar_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'spa': Icons.spa_rounded,
  };

  @override
  void initState() {
    super.initState();
    final p = widget.program;
    _ptsCtrl.text = p.pointsPerUnit.toString();
    _stampAmountCtrl.text = p.stampAmount.toString();

    if (p.stampIcon != null) {
      _selectedIcon = p.stampIcon!;
    }

    if (p.brandColor != null && p.brandColor!.startsWith('#')) {
      final hex = p.brandColor!.replaceAll('#', '');
      try {
        _selectedColor = Color(int.parse(hex, radix: 16));
      } on Exception catch (_) {}
    }

    if (p.customization != null) {
      _holographicEnabled = p.customization!.holographicEnabled;
      _auraStyle = p.customization!.auraStyle;
      _customStampUrlCtrl.text = p.customization!.customStampUrl ?? '';
    }

    for (final r in p.rewards) {
      final rw = _RewardFormData();
      rw.nameCtrl.text = r.name;
      rw.descCtrl.text = r.description;
      rw.costCtrl.text = r.pointsCost.toString();
      rw.imgUrlCtrl.text = r.imageUrl ?? '';
      _rewards.add(rw);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final commerce = ref.read(currentCommerceProvider);
    if (commerce != null) {
      _rewardPerStamp = commerce.gamificationSettings.rewardPerStamp.toDouble();
      _rewardPerPrize = commerce.gamificationSettings.rewardPerPrize.toDouble();
    }
  }

  @override
  void dispose() {
    _ptsCtrl.dispose();
    _stampAmountCtrl.dispose();
    _customStampUrlCtrl.dispose();
    for (var r in _rewards) {
      r.dispose();
    }
    super.dispose();
  }

  void _addReward() {
    setState(() {
      _rewards.add(_RewardFormData());
    });
  }

  void _removeReward(int index) {
    setState(() {
      _rewards[index].dispose();
      _rewards.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final commerce = ref.read(currentCommerceProvider);
    if (commerce == null) {
      setState(() => _error = 'No se encontró el comercio activo.');
      return;
    }

    if (!commerce.canModifyLoyaltySettings) {
      setState(() => _error = 'Debes esperar al cooldown de modificación (${commerce.subscriptionTier == SubscriptionTier.pro ? '24h' : '30 días'})');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final isNew = widget.program.id.isEmpty;
      final gamificationSettings = GamificationSettings(
        rewardPerStamp: _rewardPerStamp.toInt(),
        rewardPerPrize: _rewardPerPrize.toInt(),
      );

      final updatedProgram = widget.program.copyWith(
        name: 'Programa de Fidelidad', // Generic internal name
        description: '', 
        pointsPerUnit: int.parse(_ptsCtrl.text),
        stampAmount: int.parse(_stampAmountCtrl.text),
        stampIcon: _selectedIcon,
        brandColor:
            '#${_selectedColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
        rewards: _rewards
            .map(
              (r) => Reward(
                id: '',
                programId: commerce.id, // Standardized to commerce ID
                name: r.nameCtrl.text.trim(),
                description: r.descCtrl.text.trim(),
                pointsCost: int.parse(r.costCtrl.text.trim()),
                stock: -1,
                isActive: true,
                imageUrl: r.imgUrlCtrl.text.trim().isEmpty
                    ? null
                    : r.imgUrlCtrl.text.trim(),
              ),
            )
            .toList(),
        customization: CardCustomization(
          holographicEnabled: commerce.hasPremiumAccess ? _holographicEnabled : false,
          auraStyle: commerce.hasPremiumAccess ? _auraStyle : 'solar',
          customStampUrl: commerce.hasPremiumAccess && _customStampUrlCtrl.text.trim().isNotEmpty 
              ? _customStampUrlCtrl.text.trim() 
              : null,
        ),
      );

      final result = isNew
          ? await getIt<CreateLoyaltyProgramUseCase>()(
              CreateProgramParams(
                commerceId: commerce.id,
                gamificationSettings: gamificationSettings,
                program: updatedProgram,
              ),
            ).run()
          : await getIt<UpdateLoyaltyProgramUseCase>()(
              UpdateProgramParams(
                commerceId: commerce.id,
                gamificationSettings: gamificationSettings,
                program: updatedProgram,
              ),
            ).run();

      if (!mounted) return;
      result.fold(
        (failure) => setState(() {
          _isLoading = false;
          _error = failure.message;
        }),
        (_) {
          ref.invalidate(commerceProgramsProvider);
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Programa de Lealtad guardado exitosamente'),
              backgroundColor: AppColors.success,
            ),
          );
        },
      );
    } catch (e, st) {
      AppLogger.e('LoyaltyConfig', 'Submit failed', e, st);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Error inesperado: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final commerce = ref.watch(currentCommerceProvider);
    if (commerce != null && !_isInitialized) {
      _isInitialized = true;
    }

    final activeCommerce = commerce;

    return Scaffold(
      appBar: AppBar(title: const Text('Configurar Programa')),
      body: (_isInitialized || activeCommerce != null)
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (activeCommerce != null &&
                        !activeCommerce.canModifyLoyaltySettings)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.amber.withAlpha(50),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.timer_outlined, color: Colors.orange),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Modificación bloqueada temporalmente por Cooldown. Revisa los detalles según tu suscripción.',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    // ── REAL-TIME PREVIEW ──────────────────────────────────────────
                    const Gap(16),
                    Text(
                      'Vista Previa de tu Tarjeta',
                      style: textTheme.labelLarge?.copyWith(
                        color: _brandColors.first,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    const Gap(12),
                    if (activeCommerce != null)
                      AnimatedStampCard(
                        commerce: activeCommerce.copyWith(
                          userProgress: CommerceProgress(
                            clientId: activeCommerce.ownerId,
                            commerceId: activeCommerce.id,
                            currentStamps: 3,
                            lastTransactionDate: null,
                          ),
                        ),
                        program: widget.program.copyWith(
                          brandColor:
                              '#${_selectedColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
                          stampIcon: _selectedIcon,
                          stampAmount: int.tryParse(_stampAmountCtrl.text) ?? 10,
                          customization: CardCustomization(
                            holographicEnabled: activeCommerce.hasPremiumAccess ? _holographicEnabled : false,
                            auraStyle: activeCommerce.hasPremiumAccess ? _auraStyle : 'solar',
                            customStampUrl: activeCommerce.hasPremiumAccess && _customStampUrlCtrl.text.trim().isNotEmpty
                                ? _customStampUrlCtrl.text.trim()
                                : null,
                          ),
                          rewards: _rewards.isNotEmpty
                              ? [
                                  Reward(
                                      id: '',
                                      programId: '',
                                      name: _rewards.first.nameCtrl.text,
                                      description: '',
                                      pointsCost: 10,
                                      isActive: true,
                                      stock: -1)
                                ]
                              : [],
                        ),
                      ),
                    const Gap(32),
                    Text('Configuración de Puntos',
                        style: textTheme.titleMedium),
                    const Gap(16),

                    // Points per purchase
                    TextFormField(
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      controller: _ptsCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Puntos por unidad / compra *',
                        prefixIcon: Icon(Icons.stars_rounded),
                        hintText: 'Ej: 10',
                        suffixText: 'pts',
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Campo requerido';
                        final n = int.tryParse(v);
                        if (n == null || n < 1) return 'Mínimo 1 punto';
                        if (n > 10000) return 'Máximo 10,000 puntos';
                        return null;
                      },
                    ),

                    // Target Stamps (RESTRICTED)
                    const Gap(24),
                    Text(
                      'Cantidad de Sellos',
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Gap(8),
                    if (activeCommerce != null &&
                        !activeCommerce.hasPremiumAccess)
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 5, label: Text('5')),
                          ButtonSegment(value: 10, label: Text('10')),
                          ButtonSegment(value: 15, label: Text('15')),
                        ],
                        selected: {int.tryParse(_stampAmountCtrl.text) ?? 10},
                        onSelectionChanged: (set) {
                          setState(() {
                            _stampAmountCtrl.text = set.first.toString();
                          });
                        },
                      )
                    else
                      Column(
                        children: [
                          Slider(
                            value: (int.tryParse(_stampAmountCtrl.text) ?? 10)
                                .toDouble(),
                            min: 1,
                            max: 30,
                            divisions: 29,
                            label: _stampAmountCtrl.text,
                            onChanged: (v) {
                              setState(() {
                                _stampAmountCtrl.text = v.toInt().toString();
                              });
                            },
                          ),
                          Text('Selecciona de 1 a 30 sellos (Beneficio Pro)',
                              style: textTheme.bodySmall),
                        ],
                      ),
                    const Gap(24),

                    Text('Personalización Visual',
                        style: textTheme.titleMedium),
                    const Gap(16),

                    // Color Picker
                    Text(
                      'Color representativo',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Gap(8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _brandColors.map((color) {
                        final isSelected = _selectedColor == color;
                        return InkWell(
                          onTap: () => setState(() => _selectedColor = color),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(color: colorScheme.onSurface, width: 3)
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                      const BoxShadow(color: Colors.black26, blurRadius: 4),
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const Gap(24),

                    // Icon Picker
                    Text(
                      'Icono del sello',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Gap(8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _stampIcons.entries.map((entry) {
                        final key = entry.key;
                        final icon = entry.value;
                        final isSelected = _selectedIcon == key;
                        return InkWell(
                          onTap: () => setState(() => _selectedIcon = key),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? _selectedColor.withAlpha(50)
                                  : colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(color: _selectedColor, width: 2)
                                  : Border.all(color: Colors.transparent, width: 2),
                            ),
                            child: Icon(
                              icon,
                              color: isSelected
                                  ? _selectedColor
                                  : colorScheme.onSurfaceVariant,
                              size: 28,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const Gap(32),

                    // ── PREMIUM CUSTOMIZATION ───────────────────────────────
                    Text('Experiencia Premium (PRO)', style: textTheme.titleMedium?.copyWith(color: Colors.amber)),
                    const Gap(16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: activeCommerce?.hasPremiumAccess == true 
                            ? colorScheme.surfaceContainerHighest.withAlpha(100)
                            : Colors.grey.withAlpha(30),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: activeCommerce?.hasPremiumAccess == true 
                              ? Colors.amber.withAlpha(100)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (activeCommerce?.hasPremiumAccess != true) ...[
                            const Row(
                              children: [
                                Icon(Icons.lock_rounded, color: Colors.amber, size: 20),
                                Gap(8),
                                Text('Requiere Plan Profesional', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                              ],
                            ),
                            const Gap(16),
                          ],
                          
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Efecto Holográfico', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('La tarjeta reacciona al movimiento del dispositivo.'),
                            value: _holographicEnabled,
                            onChanged: activeCommerce?.hasPremiumAccess == true 
                                ? (v) => setState(() => _holographicEnabled = v)
                                : null,
                            activeColor: Colors.amber,
                          ),
                          const Gap(16),
                          
                          Text('Estilo de Resplandor (Aura)', style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const Gap(8),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'solar', label: Text('Solar')),
                              ButtonSegment(value: 'neon', label: Text('Neón')),
                              ButtonSegment(value: 'ethereal', label: Text('Etéreo')),
                            ],
                            selected: {_auraStyle},
                            onSelectionChanged: activeCommerce?.hasPremiumAccess == true 
                                ? (set) => setState(() => _auraStyle = set.first)
                                : null,
                          ),
                          const Gap(24),
                          
                          Text('Logo como Sello Personalizado', style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const Gap(8),
                          TextFormField(
                            controller: _customStampUrlCtrl,
                            enabled: activeCommerce?.hasPremiumAccess == true,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'https://tu-imagen.png',
                              prefixIcon: Icon(Icons.link),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(32),

                    // Gamification Settings (RESTRICTED)
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer.withAlpha(100),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: colorScheme.secondary.withAlpha(50),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.videogame_asset_rounded,
                                    color: colorScheme.secondary,
                                  ),
                                  const Gap(8),
                                  Text(
                                    'Gamificación (EXP)',
                                    style: textTheme.titleMedium?.copyWith(
                                      color: colorScheme.secondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const Gap(8),
                              Text(
                                'Define la Experiencia (EXP) que ganarán tus clientes para subir de rango.',
                                style: textTheme.bodySmall,
                              ),
                              const Gap(24),
                              Text(
                                'EXP por Sello: ${_rewardPerStamp.toInt()}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Slider(
                                value: _rewardPerStamp,
                                min: 10,
                                max: 200,
                                onChanged: (activeCommerce?.isExpCustomizationLocked ?? true)
                                  ? null 
                                  : (v) => setState(() => _rewardPerStamp = v),
                              ),
                              const Gap(16),
                              Text(
                                'EXP extra por Premio: ${_rewardPerPrize.toInt()}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Slider(
                                value: _rewardPerPrize,
                                min: 50,
                                max: 1000,
                                onChanged: (activeCommerce?.isExpCustomizationLocked ?? true)
                                  ? null 
                                  : (v) => setState(() => _rewardPerPrize = v),
                              ),
                            ],
                          ),
                        ),
                        if (activeCommerce?.isExpCustomizationLocked ?? true)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(150),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withAlpha(200),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.lock_rounded, color: Colors.amber, size: 16),
                                      SizedBox(width: 8),
                                      Text(
                                        'CARACTERÍSTICA PRO',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Error
                    if (_error != null) ...[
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
                              Icons.error_outline,
                              color: colorScheme.onErrorContainer,
                            ),
                            const Gap(8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(color: colorScheme.onErrorContainer),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Gap(32),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Recompensas Iniciales', style: textTheme.titleMedium),
                        TextButton.icon(
                          onPressed: _addReward,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Agregar'),
                        ),
                      ],
                    ),
                    const Gap(8),
                    if (_rewards.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'No hay recompensas.\nPodés agregarlas más tarde.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      ..._rewards.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final r = entry.value;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          color: colorScheme.surfaceContainerLow,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Recompensa #${idx + 1}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _removeReward(idx),
                                    ),
                                  ],
                                ),
                                const Gap(8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Image Preview Box
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: colorScheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(12),
                                        image: r.imgUrlCtrl.text.isNotEmpty
                                            ? DecorationImage(
                                                image: NetworkImage(
                                                  r.imgUrlCtrl.text,
                                                ),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child: r.imgUrlCtrl.text.isEmpty
                                          ? const Icon(
                                              Icons.image_outlined,
                                              color: Colors.grey,
                                            )
                                          : null,
                                    ),
                                    const Gap(16),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          TextFormField(
                                            autovalidateMode:
                                                AutovalidateMode.onUserInteraction,
                                            controller: r.nameCtrl,
                                            style: textTheme.bodyMedium,
                                            decoration: const InputDecoration(
                                              labelText: 'Nombre *',
                                              hintText: 'Ej: 1 Helado Gratis',
                                              isDense: true,
                                            ),
                                            validator: (v) => v == null || v.isEmpty
                                                ? 'Requerido'
                                                : null,
                                          ),
                                          const Gap(12),
                                          TextFormField(
                                            autovalidateMode:
                                                AutovalidateMode.onUserInteraction,
                                            controller: r.costCtrl,
                                            keyboardType: TextInputType.number,
                                            style: textTheme.bodyMedium,
                                            inputFormatters: [
                                              FilteringTextInputFormatter.digitsOnly,
                                            ],
                                            decoration: const InputDecoration(
                                              labelText: 'Costo en Sellos *',
                                              isDense: true,
                                            ),
                                            validator: (v) => v == null || v.isEmpty
                                                ? 'Requerido'
                                                : null,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Gap(12),
                                TextFormField(
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  controller: r.imgUrlCtrl,
                                  style: textTheme.bodyMedium,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'URL de Imagen (Opcional)',
                                    isDense: true,
                                    prefixIcon: Icon(Icons.link_rounded),
                                  ),
                                ),
                                const Gap(12),
                                TextFormField(
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  controller: r.descCtrl,
                                  style: textTheme.bodyMedium,
                                  decoration: const InputDecoration(
                                    labelText: 'Descripción Corta (Opcional)',
                                    isDense: true,
                                  ),
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),

                    const Gap(32),

                    _isLoading
                        ? const AppLoadingIndicator(height: 52)
                        : FilledButton.icon(
                            onPressed: _submit,
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Guardar Programa'),
                          ),
                    const Gap(8),
                    OutlinedButton(
                      onPressed: () => context.pop(),
                      child: const Text('Cancelar'),
                    ),
                  ],
                ),
              ),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

}

class _RewardFormData {
  final nameCtrl = TextEditingController();
  final costCtrl = TextEditingController();
  final imgUrlCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  void dispose() {
    nameCtrl.dispose();
    costCtrl.dispose();
    imgUrlCtrl.dispose();
    descCtrl.dispose();
  }
}
