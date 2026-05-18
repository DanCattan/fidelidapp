import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/presentation/viewmodels/loyalty/loyalty_program_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

class ClientPreviewOverlay extends ConsumerStatefulWidget {
  const ClientPreviewOverlay({
    super.key,
    required this.previewData,
    required this.onCancel,
    required this.onSuccess,
  });

  final Map<String, dynamic> previewData;
  final VoidCallback onCancel;
  final VoidCallback onSuccess;

  @override
  ConsumerState<ClientPreviewOverlay> createState() => _ClientPreviewOverlayState();
}

class _ClientPreviewOverlayState extends ConsumerState<ClientPreviewOverlay> {
  bool _isProcessing = false;
  bool _addStamp = true;
  bool _redeemReward = false;
  final Set<String> _selectedGifts = {};
  String? _selectedRewardId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final currentStamps = widget.previewData['currentStamps'] as int? ?? 0;
    final maxStamps = widget.previewData['maxStamps'] as int? ?? 10;
    if (currentStamps >= maxStamps) {
      _redeemReward = true;
    }
    
    // Automatically select gifts
    final pendingGifts = widget.previewData['pendingGifts'] as List?;
    if (pendingGifts != null) {
      for (final g in pendingGifts) {
        _selectedGifts.add((g as Map<String, dynamic>)['id'] as String);
      }
    }
  }

  Future<void> _confirmTransaction() async {
    setState(() {
      _isProcessing = true;
      _error = null;
    });

    try {
      final programs = await ref.read(commerceProgramsProvider.future);
      if (programs.isEmpty) throw Exception('Programa no encontrado');
      final program = programs.first;
      
      final sessionId = widget.previewData['sessionId'] as String;

      final actions = <Map<String, dynamic>>[];
      if (_addStamp) {
        actions.add({'type': 'add_stamp', 'amount': 1});
      }
      if (_redeemReward) {
        final selectedReward = program.rewards.firstWhere((r) => r.id == _selectedRewardId, orElse: () => program.rewards.first);
        actions.add({
          'type': 'redeem_reward', 
          'cost': program.stampAmount,
          'rewardId': selectedReward.id,
          'rewardName': selectedReward.name,
        });
      }
      for (final giftId in _selectedGifts) {
        actions.add({'type': 'redeem_surprise_gift', 'giftId': giftId});
      }

      final functions = getIt<FirebaseFunctions>();
      await functions.httpsCallable('confirmSession').call({
        'sessionId': sessionId,
        'programId': program.id,
        'actions': actions,
      });

      if (mounted) {
        widget.onSuccess();
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted) setState(() => _error = e.message ?? 'Error del servidor');
    } on Exception catch (e) {
      if (mounted) setState(() => _error = 'Error inesperado: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientName = widget.previewData['clientName'] as String? ?? 'Cliente';
    final globalTier = widget.previewData['globalTier'] as String? ?? 'bronze';
    final localTier = widget.previewData['localTier'] as String? ?? 'bronze';
    final programsAsync = ref.watch(commerceProgramsProvider);
    final program = programsAsync.value?.firstOrNull;
    
    final currentStamps = (widget.previewData['currentStamps'] as num?)?.toInt() ?? 0;
    final maxStamps = (widget.previewData['maxStamps'] as num?)?.toInt() ?? 10;
    final streakResetWarning = widget.previewData['streakResetWarning'] == true;
    final benefitsSuspended = widget.previewData['benefitsSuspended'] == true;
    
    final canRedeem = currentStamps >= maxStamps;
    final theme = Theme.of(context);
    
    // Initialize selected reward if not set
    if (_selectedRewardId == null && program != null && program.rewards.isNotEmpty) {
      _selectedRewardId = program.rewards.first.id;
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
      ),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.accent,
                child: Icon(Icons.person, color: Colors.white, size: 32),
              ),
              const Gap(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Global: ${globalTier.toUpperCase()} • Local: ${localTier.toUpperCase()}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          if (streakResetWarning || benefitsSuspended) ...[
            const Gap(20),
            if (streakResetWarning)
              const _WarningBanner(
                icon: Icons.local_fire_department_rounded,
                color: Colors.orange,
                title: 'Racha Reiniciada',
                message: 'El cliente superó el límite de inactividad.',
              ),
            if (streakResetWarning && benefitsSuspended) const Gap(8),
            if (benefitsSuspended)
              const _WarningBanner(
                icon: Icons.ac_unit_rounded,
                color: Colors.lightBlue,
                title: 'Beneficios Congelados',
                message: 'Visita necesaria para reactivar ventajas VIP.',
              ),
          ],
          
          const Gap(24),
          
          // Loyalty Section
          // Loyalty Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: canRedeem ? Colors.amber.withValues(alpha: 0.1) : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: canRedeem ? Border.all(color: Colors.amber.withValues(alpha: 0.5), width: 2) : Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  canRedeem ? '🌟 ¡Recompensa Disponible!' : 'Acciones de Fidelización:',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: canRedeem ? Colors.amber.shade700 : theme.colorScheme.onSurface,
                  ),
                ),
                const Gap(16),
                _ActionToggleCard(
                  title: 'Sumar 1 Sello de Visita',
                  subtitle: 'Progreso: $currentStamps / $maxStamps',
                  icon: Icons.add_circle_rounded,
                  isActive: _addStamp,
                  activeColor: canRedeem ? Colors.amber.shade700 : theme.colorScheme.primary,
                  onTap: () => setState(() => _addStamp = !_addStamp),
                ),
                if (canRedeem) ...[
                  const Gap(12),
                  _ActionToggleCard(
                    title: 'Canjear Recompensa',
                    subtitle: 'Descuenta los sellos necesarios',
                    icon: Icons.card_giftcard_rounded,
                    isActive: _redeemReward,
                    activeColor: Colors.amber.shade700,
                    onTap: () => setState(() => _redeemReward = !_redeemReward),
                  ),
                ],
                if (canRedeem && _redeemReward && program != null && program.rewards.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedRewardId,
                      decoration: InputDecoration(
                        labelText: 'Seleccionar Premio',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      items: program.rewards.map((r) {
                        return DropdownMenuItem(
                          value: r.id,
                          child: Text(r.name, style: const TextStyle(fontSize: 14)),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedRewardId = val),
                    ),
                  ),
              ],
            ),
          ),

          // Solo Leveling Surprise Gifts Section
          if ((widget.previewData['pendingGifts'] as List?)?.isNotEmpty == true) ...[
            const Gap(16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0033).withValues(alpha: 0.8), // Deep purple
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF00FFFF).withValues(alpha: 0.6), width: 2), // Cyan border
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4B0082).withValues(alpha: 0.3),
                    blurRadius: 15,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Gap(16),
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, color: Color(0xFF00FFFF), size: 20),
                      Gap(8),
                      Text(
                        'REGALOS MISTERIOSOS DETECTADOS',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF00FFFF),
                          letterSpacing: 1.2,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Gap(16),
                  ...((widget.previewData['pendingGifts'] as List).map((g) {
                    final giftMap = g as Map<String, dynamic>;
                    final giftId = giftMap['id'] as String;
                    final giftName = giftMap['gift_name'] as String? ?? 'Regalo Sorpresa';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: _ActionToggleCard(
                        title: giftName,
                        subtitle: 'Canjear sin costo de sellos',
                        icon: Icons.flash_on_rounded,
                        isActive: _selectedGifts.contains(giftId),
                        activeColor: const Color(0xFF00FFFF),
                        inactiveColor: Colors.white24,
                        textColor: Colors.white,
                        onTap: () {
                          setState(() {
                            if (_selectedGifts.contains(giftId)) {
                              _selectedGifts.remove(giftId);
                            } else {
                              _selectedGifts.add(giftId);
                            }
                          });
                        },
                      ),
                    );
                  })),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const Gap(16),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const Gap(32),
          if (_isProcessing)
            const Center(child: CircularProgressIndicator())
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onCancel,
                    child: const Text('Cancelar'),
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: FilledButton(
                    onPressed: _confirmTransaction,
                    child: const Text('Confirmar'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  message,
                  style: TextStyle(
                    color: color.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionToggleCard extends StatelessWidget {
  const _ActionToggleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isActive,
    required this.activeColor,
    this.inactiveColor,
    this.textColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool isActive;
  final Color activeColor;
  final Color? inactiveColor;
  final Color? textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentInactiveColor = inactiveColor ?? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    final currentTextColor = textColor ?? theme.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? activeColor.withValues(alpha: 0.2) : currentInactiveColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? activeColor.withValues(alpha: 0.8) : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isActive ? activeColor : currentInactiveColor.withValues(alpha: 1.0),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isActive ? Colors.white : (textColor?.withValues(alpha: 0.6) ?? Colors.grey),
                size: 20,
              ),
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isActive ? currentTextColor : currentTextColor.withValues(alpha: 0.7),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: currentTextColor.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            if (isActive)
              Icon(Icons.check_circle_rounded, color: activeColor)
            else
              Icon(Icons.circle_outlined, color: currentTextColor.withValues(alpha: 0.2)),
          ],
        ),
      ),
    );
  }
}

