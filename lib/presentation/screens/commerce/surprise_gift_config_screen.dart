// lib/presentation/screens/commerce/surprise_gift_config_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Commerce-facing screen to CRUD their Surprise Gift rules.
// Accessed from the commerce account screen.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math';

import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';
import 'package:fidelidapp/presentation/screens/commerce/gift_metrics_screen.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_settings_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

class SurpriseGiftConfigScreen extends ConsumerWidget {
  const SurpriseGiftConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(gamificationSettingsProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: const Text('Regalos Sorpresa'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: 'Métricas',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const GiftMetricsScreen(),
              ),
            ),
          ),
          settingsAsync.whenOrNull(
                data: (settings) => IconButton(
                  icon: const Icon(Icons.add_rounded),
                  tooltip: 'Nuevo regalo',
                  onPressed: () =>
                      _showGiftEditor(context, ref, settings, null),
                ),
              ) ??
              const SizedBox.shrink(),
          const Gap(8),
        ],
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (settings) {
          final gifts = settings.surpriseGifts;

          if (gifts.isEmpty) {
            return AppEmptyState(
              icon: Icons.card_giftcard_rounded,
              title: 'Sin regalos configurados',
              message: 'Toca "+" para crear tu primer regalo sorpresa.',
              actionLabel: 'Crear Regalo',
              onAction: () => _showGiftEditor(context, ref, settings, null),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            itemCount: gifts.length,
            separatorBuilder: (_, __) => const Gap(12),
            itemBuilder: (ctx, i) => _GiftRuleCard(
              gift: gifts[i],
              onEdit: () => _showGiftEditor(context, ref, settings, gifts[i]),
              onToggle: (enabled) =>
                  _toggleGift(ref, settings, gifts[i], enabled),
              onDelete: () => _deleteGift(context, ref, settings, gifts[i]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showGiftEditor(
    BuildContext context,
    WidgetRef ref,
    GamificationSettings settings,
    SurpriseGift? existing,
  ) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GiftEditorSheet(
        existing: existing,
        onSave: (gift) => _saveGift(ref, settings, existing, gift),
      ),
    );
  }

  Future<void> _saveGift(
    WidgetRef ref,
    GamificationSettings settings,
    SurpriseGift? existing,
    SurpriseGift newGift,
  ) async {
    List<SurpriseGift> updated;
    if (existing != null) {
      updated = settings.surpriseGifts
          .map((g) => g.id == existing.id ? newGift : g)
          .toList();
    } else {
      updated = [...settings.surpriseGifts, newGift];
    }
    await _persist(ref, settings.copyWith(surpriseGifts: updated));
  }

  Future<void> _toggleGift(
    WidgetRef ref,
    GamificationSettings settings,
    SurpriseGift gift,
    bool enabled,
  ) async {
    final updated = settings.surpriseGifts
        .map((g) => g.id == gift.id ? g.copyWith(isEnabled: enabled) : g)
        .toList();
    await _persist(ref, settings.copyWith(surpriseGifts: updated));
  }

  Future<void> _deleteGift(
    BuildContext context,
    WidgetRef ref,
    GamificationSettings settings,
    SurpriseGift gift,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Eliminar regalo?'),
        content: Text('Se eliminará "${gift.name}" permanentemente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final updated = settings.surpriseGifts
        .where((g) => g.id != gift.id)
        .toList();
    await _persist(ref, settings.copyWith(surpriseGifts: updated));
  }

  Future<void> _persist(WidgetRef ref, GamificationSettings settings) async {
    await saveGamificationSettings(ref, settings);
  }
}

// ── Gift Rule Card ─────────────────────────────────────────────────────────────
class _GiftRuleCard extends StatelessWidget {
  const _GiftRuleCard({
    required this.gift,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });
  final SurpriseGift gift;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isActive = gift.isCurrentlyActive;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? cs.primary.withAlpha(60)
              : cs.outlineVariant.withAlpha(40),
        ),
        boxShadow: [
          BoxShadow(
            color: isActive ? cs.primary.withAlpha(12) : cs.shadow.withAlpha(6),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isActive
                ? cs.primary.withAlpha(20)
                : cs.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.card_giftcard_rounded,
            color: isActive ? cs.primary : cs.outline,
            size: 20,
          ),
        ),
        title: Text(
          gift.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: isActive ? cs.onSurface : cs.outline,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Gap(3),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, size: 12, color: cs.primary),
                    const Gap(4),
                    Text(
                      gift.trigger.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (gift.triggerValue != null)
                  Text(
                    'cada ${gift.triggerValue} visitas',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.outline,
                    ),
                  ),
              ],
            ),
            const Gap(4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 12, color: cs.outline),
                    const Gap(4),
                    Text(
                      'Caduca ${gift.giftValidDays}d',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.outline,
                      ),
                    ),
                  ],
                ),
                if (gift.activeUntil != null)
                  Text(
                    'Hasta ${DateFormat("dd/MM/yy").format(gift.activeUntil!)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const Gap(4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: gift.rewardType == GiftRewardType.bonusStamps
                    ? Colors.orange.withAlpha(25)
                    : cs.primaryContainer.withAlpha(60),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                gift.rewardType == GiftRewardType.bonusStamps
                    ? '🎯 ${gift.bonusStampsAmount} sellos extra'
                    : '🎁 ${gift.redeemableItemName ?? gift.name}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: gift.rewardType == GiftRewardType.bonusStamps
                      ? Colors.orange.shade700
                      : cs.primary,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch.adaptive(
              value: gift.isEnabled,
              onChanged: onToggle,
              activeTrackColor: cs.primary,
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: cs.outline),
              onSelected: (val) {
                if (val == 'edit') onEdit();
                if (val == 'delete') onDelete();
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      Gap(12),
                      Text('Editar'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 20, color: cs.error),
                      const Gap(12),
                      Text('Eliminar', style: TextStyle(color: cs.error)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Gift Editor Bottom Sheet ───────────────────────────────────────────────────
class _GiftEditorSheet extends StatefulWidget {
  const _GiftEditorSheet({this.existing, required this.onSave});
  final SurpriseGift? existing;
  final ValueChanged<SurpriseGift> onSave;

  @override
  State<_GiftEditorSheet> createState() => _GiftEditorSheetState();
}

class _GiftEditorSheetState extends State<_GiftEditorSheet> {
  final _nameCtrl = TextEditingController();
  final _itemNameCtrl = TextEditingController();
  SurpriseTrigger _trigger = SurpriseTrigger.nextStamp;
  int _triggerValue = 5;
  int _validDays = 7;
  bool _hasTimeWindow = false;
  DateTime? _activeUntil;
  GiftRewardType _rewardType = GiftRewardType.redeemableItem;
  int _bonusStampsAmount = 2;
  bool _isSingleUse = true;

  @override
  void initState() {
    super.initState();
    if (widget.existing case final g?) {
      _nameCtrl.text = g.name;
      _trigger = g.trigger;
      _triggerValue = g.triggerValue ?? 5;
      _validDays = g.giftValidDays;
      _hasTimeWindow = g.activeUntil != null;
      _activeUntil = g.activeUntil;
      _rewardType = g.rewardType;
      _bonusStampsAmount = g.bonusStampsAmount;
      _itemNameCtrl.text = g.redeemableItemName ?? '';
      _isSingleUse = g.isSingleUse;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _itemNameCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final gift = SurpriseGift(
      id:
          widget.existing?.id ??
          DateTime.now().millisecondsSinceEpoch.toRadixString(16) +
              Random().nextInt(9999).toString(),
      name: name,
      trigger: _trigger,
      triggerValue: _trigger == SurpriseTrigger.everyNVisits
          ? _triggerValue
          : null,
      isEnabled: widget.existing?.isEnabled ?? true,
      isSingleUse: _isSingleUse,
      activeUntil: _hasTimeWindow ? _activeUntil : null,
      giftValidDays: _validDays,
      rewardType: _rewardType,
      bonusStampsAmount: _bonusStampsAmount,
      redeemableItemName: _rewardType == GiftRewardType.redeemableItem
          ? (_itemNameCtrl.text.trim().isNotEmpty ? _itemNameCtrl.text.trim() : null)
          : null,
    );
    widget.onSave(gift);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isEditing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Gap(20),

              Text(
                isEditing ? 'Editar Regalo' : 'Nuevo Regalo Sorpresa',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Gap(20),

              // Name
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Nombre del regalo',
                  hintText: 'Ej: Café gratis, 2x sellos, Postre de regalo',
                  prefixIcon: const Icon(Icons.card_giftcard_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const Gap(20),

              // Reward Type
              Text(
                '¿Qué recibe el cliente?',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: GiftRewardType.values.map((t) {
                  final selected = _rewardType == t;
                  return FilterChip(
                    label: Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: selected ? cs.onPrimaryContainer : cs.onSurface,
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    avatar: Icon(
                      t == GiftRewardType.bonusStamps
                          ? Icons.content_copy_rounded
                          : Icons.card_giftcard_rounded,
                      size: 16,
                      color: selected ? cs.primary : cs.outline,
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _rewardType = t),
                    selectedColor: cs.primaryContainer,
                    checkmarkColor: cs.primary,
                    side: BorderSide(
                      color: selected ? cs.primary : cs.outline.withAlpha(80),
                      width: 1,
                    ),
                    backgroundColor: cs.surface,
                  );
                }).toList(),
              ),
              const Gap(12),

              // Conditional: bonus stamps amount or item name
              if (_rewardType == GiftRewardType.bonusStamps)
                Row(
                  children: [
                    Text('Cantidad de sellos extra:',
                        style: theme.textTheme.bodyMedium),
                    const Gap(12),
                    DropdownButton<int>(
                      value: _bonusStampsAmount,
                      items: [2, 3, 5]
                          .map((n) => DropdownMenuItem(
                                value: n,
                                child: Text('$n sellos'),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _bonusStampsAmount = v ?? 2),
                    ),
                  ],
                )
              else
                TextField(
                  controller: _itemNameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nombre del premio',
                    hintText: 'Ej: Café gratis, Postre de regalo',
                    prefixIcon: const Icon(Icons.local_offer_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    helperText: 'Si lo dejas vacío se usará el nombre del regalo.',
                  ),
                ),
              const Gap(20),

              // Trigger
              Text(
                '¿Cuándo se entrega?',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SurpriseTrigger.values.map((t) {
                  final selected = _trigger == t;
                  return FilterChip(
                    label: Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: selected ? cs.onPrimaryContainer : cs.onSurface,
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _trigger = t),
                    selectedColor: cs.primaryContainer,
                    checkmarkColor: cs.primary,
                    showCheckmark: true,
                    side: BorderSide(
                      color: selected ? cs.primary : cs.outline.withAlpha(80),
                      width: 1,
                    ),
                    backgroundColor: cs.surface,
                  );
                }).toList(),
              ),

              // Birthday week anti-fraud info
              if (_trigger == SurpriseTrigger.birthdayWeek) ...[
                const Gap(12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withAlpha(60)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 18, color: Colors.amber),
                      const Gap(8),
                      Expanded(
                        child: Text(
                          'Solo aplica si el cliente ya completó al menos 1 tarjeta de sellos.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.amber.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // If every N visits — show N picker
              if (_trigger == SurpriseTrigger.everyNVisits) ...[
                const Gap(16),
                Row(
                  children: [
                    Text('Cada', style: theme.textTheme.bodyMedium),
                    const Gap(12),
                    DropdownButton<int>(
                      value: _triggerValue,
                      items: [2, 3, 5, 7, 10, 15, 20]
                          .map(
                            (n) => DropdownMenuItem(
                              value: n,
                              child: Text('$n visitas'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _triggerValue = v ?? 5),
                    ),
                  ],
                ),
              ],

              const Gap(20),

              // Days to claim
              Text(
                '¿Cuánto tiempo tiene el cliente para reclamarlo?',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Gap(8),
              Wrap(
                spacing: 8,
                children: [1, 3, 7, 14, 30].map((d) {
                  final selected = _validDays == d;
                  return ChoiceChip(
                    label: Text(
                      '${d}d',
                      style: TextStyle(
                        color: selected ? cs.onPrimaryContainer : cs.onSurface,
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() => _validDays = d),
                    selectedColor: cs.primaryContainer,
                    side: BorderSide(
                      color: selected ? cs.primary : cs.outline.withAlpha(80),
                      width: 1,
                    ),
                    backgroundColor: cs.surface,
                  );
                }).toList(),
              ),
              const Gap(20),

              // Single Use Toggle
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isSingleUse,
                onChanged: (v) => setState(() => _isSingleUse = v),
                title: const Text(
                  'Uso único',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  _isSingleUse
                      ? 'El cliente lo recibe solo una vez.'
                      : 'El cliente puede recibirlo múltiples veces.',
                  style: const TextStyle(fontSize: 12),
                ),
              ),

              // Time window toggle
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _hasTimeWindow,
                onChanged: (v) => setState(() => _hasTimeWindow = v),
                title: const Text(
                  'Ventana de tiempo',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Activo solo hasta una fecha específica',
                  style: TextStyle(fontSize: 12),
                ),
              ),

              if (_hasTimeWindow) ...[
                const Gap(4),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(
                    _activeUntil != null
                        ? 'Hasta ${DateFormat("dd/MM/yyyy HH:mm").format(_activeUntil!)}'
                        : 'Elegir fecha límite',
                  ),
                  onPressed: () async {
                    final now = DateTime.now();
                    // Set firstDate to the start of today to avoid minute/second discrepancies
                    final today = DateTime(now.year, now.month, now.day);

                    final initial =
                        _activeUntil != null && _activeUntil!.isAfter(today)
                        ? _activeUntil!
                        : today.add(const Duration(days: 7));

                    final date = await showDatePicker(
                      context: context,
                      initialDate: initial,
                      firstDate: today.isBefore(initial) ? today : initial,
                      lastDate: today.add(const Duration(days: 365)),
                      // Wrap in a theme that potentially resets scaling if
                      // global TextScaler is causing the Material 3 picker to crash.
                      builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: TextScaler.noScaling),
                        child: child!,
                      ),
                    );
                    if (date != null && mounted) {
                      setState(() => _activeUntil = date);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                  ),
                ),
              ],

              const Gap(28),

              FilledButton(
                onPressed: _nameCtrl.text.isNotEmpty ? _save : null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  isEditing ? 'Guardar Cambios' : 'Crear Regalo',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
