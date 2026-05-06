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
    } catch (e) {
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
              _WarningBanner(
                icon: Icons.local_fire_department_rounded,
                color: Colors.orange,
                title: 'Racha Reiniciada',
                message: 'El cliente superó el límite de inactividad.',
              ),
            if (streakResetWarning && benefitsSuspended) const Gap(8),
            if (benefitsSuspended)
              _WarningBanner(
                icon: Icons.ac_unit_rounded,
                color: Colors.lightBlue,
                title: 'Beneficios Congelados',
                message: 'Visita necesaria para reactivar ventajas VIP.',
              ),
          ],
          
          const Gap(24),
          
          // Loyalty Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: canRedeem ? Colors.amber.withValues(alpha: 0.1) : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: canRedeem ? Border.all(color: Colors.amber.withValues(alpha: 0.5), width: 2) : Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  canRedeem ? '🌟 ¡Recompensa Disponible!' : 'Acciones de Fidelización:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: canRedeem ? Colors.amber.shade700 : theme.colorScheme.onSurface,
                  ),
                ),
                const Gap(8),
                CheckboxListTile(
                  value: _addStamp,
                  onChanged: (val) => setState(() => _addStamp = val ?? false),
                  title: const Text('Sumar 1 Sello de Visita'),
                  subtitle: Text('Progreso: $currentStamps / $maxStamps'),
                  contentPadding: EdgeInsets.zero,
                  activeColor: canRedeem ? Colors.amber.shade700 : theme.colorScheme.primary,
                ),
                if (canRedeem)
                  CheckboxListTile(
                    value: _redeemReward,
                    onChanged: (val) => setState(() => _redeemReward = val ?? false),
                    title: const Text('Canjear Recompensa Regular'),
                    subtitle: const Text('Descuenta los sellos necesarios'),
                    contentPadding: EdgeInsets.zero,
                    activeColor: Colors.amber.shade700,
                  ),
                if (canRedeem && program != null && program.rewards.length > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedRewardId,
                      decoration: const InputDecoration(
                        labelText: 'Seleccionar Premio',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                if (!canRedeem)
                  const SizedBox.shrink(),
              ],
            ),
          ),

          // Solo Leveling Surprise Gifts Section
          if ((widget.previewData['pendingGifts'] as List?)?.isNotEmpty == true) ...[
            const Gap(16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A0033).withValues(alpha: 0.8), // Deep purple
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF00FFFF).withValues(alpha: 0.6), width: 2), // Cyan border
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4B0082).withValues(alpha: 0.5),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFF00FFFF), size: 20),
                      const Gap(8),
                      const Text(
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
                  const Gap(12),
                  ...((widget.previewData['pendingGifts'] as List).map((dynamic g) {
                    final giftId = g['id'] as String;
                    final giftName = g['gift_name'] as String? ?? 'Regalo Sorpresa';
                    return Theme(
                      data: Theme.of(context).copyWith(
                        unselectedWidgetColor: Colors.white54,
                      ),
                      child: CheckboxListTile(
                        value: _selectedGifts.contains(giftId),
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedGifts.add(giftId);
                            } else {
                              _selectedGifts.remove(giftId);
                            }
                          });
                        },
                        title: Text(giftName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: const Text('Canjear sin costo de sellos', style: TextStyle(color: Colors.white70)),
                        contentPadding: EdgeInsets.zero,
                        activeColor: const Color(0xFF00FFFF),
                        checkColor: const Color(0xFF1A0033),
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
  final IconData icon;
  final Color color;
  final String title;
  final String message;

  const _WarningBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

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
