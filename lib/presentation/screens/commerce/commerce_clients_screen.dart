// lib/presentation/screens/commerce/commerce_clients_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Premium CRM View for Commerces. Displays a ranked list of unique clients,
// with tier badges, loyalty metrics, and search + filter capabilities.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;

import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/presentation/viewmodels/transaction/transaction_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:fidelidapp/presentation/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

// ── Enums for sorting/filtering ───────────────────────────────────────────────
enum _SortBy { points, visits, lastSeen, redeems }

enum _FilterSegment { all, topTier, recent }

class CommerceClientsScreen extends ConsumerStatefulWidget {
  const CommerceClientsScreen({super.key});

  @override
  ConsumerState<CommerceClientsScreen> createState() =>
      _CommerceClientsScreenState();
}

class _CommerceClientsScreenState extends ConsumerState<CommerceClientsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _SortBy _sortBy = _SortBy.points;
  _FilterSegment _filter = _FilterSegment.all;
  int _visibleCount = 10;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _query = _searchCtrl.text.toLowerCase().trim());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Data Aggregation ─────────────────────────────────────────────────────
  List<_ClientStats> _buildStats(List<LoyaltyTransaction> transactions) {
    final Map<String, _ClientStats> map = {};
    for (final tx in transactions) {
      map.putIfAbsent(tx.clientId, () => _ClientStats(clientId: tx.clientId));
      final s = map[tx.clientId]!;
      if (tx.type == TransactionType.earn) {
        s.totalPointsEarned += tx.points;
        s.earnVisits++;
        if (s.lastVisit == null || tx.timestamp.isAfter(s.lastVisit!)) {
          s.lastVisit = tx.timestamp;
        }
      } else if (tx.type == TransactionType.redeem) {
        s.totalPointsRedeemed += tx.points.abs();
        s.redeemVisits++;
      }
    }

    var list = map.values.toList();

    // Filter
    final now = DateTime.now();
    if (_filter == _FilterSegment.topTier) {
      list = list.where((s) => s.totalPointsEarned >= 500).toList();
    } else if (_filter == _FilterSegment.recent) {
      list = list
          .where(
            (s) =>
                s.lastVisit != null && now.difference(s.lastVisit!).inDays <= 7,
          )
          .toList();
    }

    // Search
    if (_query.isNotEmpty) {
      list = list
          .where((s) => s.clientId.toLowerCase().contains(_query))
          .toList();
    }

    // Sort
    list.sort((a, b) {
      switch (_sortBy) {
        case _SortBy.points:
          return b.totalPointsEarned.compareTo(a.totalPointsEarned);
        case _SortBy.visits:
          return b.earnVisits.compareTo(a.earnVisits);
        case _SortBy.lastSeen:
          final bDate = b.lastVisit ?? DateTime(2000);
          final aDate = a.lastVisit ?? DateTime(2000);
          return bDate.compareTo(aDate);
        case _SortBy.redeems:
          return b.redeemVisits.compareTo(a.redeemVisits);
      }
    });

    return list;
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(commerceTransactionsProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: txAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (transactions) {
          final all = _buildStats(transactions);
          // Pre-compute overall summary from ALL (unfiltered) clients
          final totalClients = transactions
              .map((t) => t.clientId)
              .toSet()
              .length;
          final totalPoints = transactions
              .where((t) => t.type == TransactionType.earn)
              .fold<int>(0, (sum, t) => sum + t.points);
          final totalRedeems = transactions
              .where((t) => t.type == TransactionType.redeem)
              .length;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── App Bar ────────────────────────────────────────────────────
              SliverAppBar(
                expandedHeight: 110,
                pinned: true,
                floating: true,
                elevation: 0,
                automaticallyImplyLeading: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      // Fallback to home/dashboard branch if no pop stack
                      context.go('/main');
                    }
                  },
                ),
                backgroundColor: cs.surface.withAlpha(220),
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  centerTitle: false,
                  title: Text(
                    'Mis Clientes',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                actions: [
                  PopupMenuButton<_SortBy>(
                    icon: const Icon(Icons.sort_rounded),
                    tooltip: 'Ordenar por',
                    initialValue: _sortBy,
                    onSelected: (v) => setState(() => _sortBy = v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: _SortBy.points,
                        child: Text('Más puntos de experiencia'),
                      ),
                      PopupMenuItem(
                        value: _SortBy.visits,
                        child: Text('Más sellos (visitas)'),
                      ),
                      PopupMenuItem(
                        value: _SortBy.lastSeen,
                        child: Text('Actividad reciente'),
                      ),
                      PopupMenuItem(
                        value: _SortBy.redeems,
                        child: Text('Más recompensas canjeadas'),
                      ),
                    ],
                  ),
                  const Gap(8),
                ],
              ),

              // ── Summary Strip ──────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Column(
                    children: [
                      // Metrics Chips
                      Row(
                        children: [
                          _SummaryChip(
                            icon: Icons.people_alt_rounded,
                            label: '$totalClients clientes',
                            color: cs.primary,
                          ),
                          const Gap(8),
                          _SummaryChip(
                            icon: Icons.stars_rounded,
                            label: '$totalPoints pts',
                            color: AppColors.accent,
                          ),
                          const Gap(8),
                          _SummaryChip(
                            icon: Icons.card_giftcard_rounded,
                            label: '$totalRedeems canjes',
                            color: AppColors.success,
                          ),
                        ],
                      ),
                      const Gap(16),

                      // Search bar
                      Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Buscar cliente por ID…',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: _searchCtrl.clear,
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      const Gap(12),

                      // Filter segment chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FilterChip(
                              label: 'Todos',
                              icon: Icons.group_rounded,
                              selected: _filter == _FilterSegment.all,
                              onTap: () =>
                                  setState(() => _filter = _FilterSegment.all),
                            ),
                            const Gap(8),
                            _FilterChip(
                              label: 'Top (500+ pts)',
                              icon: Icons.workspace_premium_rounded,
                              selected: _filter == _FilterSegment.topTier,
                              onTap: () => setState(
                                () => _filter = _FilterSegment.topTier,
                              ),
                            ),
                            const Gap(8),
                            _FilterChip(
                              label: 'Esta semana',
                              icon: Icons.access_time_rounded,
                              selected: _filter == _FilterSegment.recent,
                              onTap: () => setState(
                                () => _filter = _FilterSegment.recent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(12),
                    ],
                  ),
                ),
              ),

              // ── Client List ────────────────────────────────────────────────
              if (all.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: _query.isNotEmpty
                        ? 'Sin resultados'
                        : 'Aún no hay clientes',
                    message: _query.isNotEmpty
                        ? 'Intenta con otro término de búsqueda.'
                        : 'Los clientes aparecerán aquí cuando escanees su QR.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        final stat = all[i];
                        final clientTxs = transactions
                            .where((t) => t.clientId == stat.clientId)
                            .toList();
                        clientTxs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
                        
                        return _ClientCrmCard(
                          stat: stat,
                          rank: i + 1,
                          history: clientTxs,
                        );
                      },
                      childCount: math.min(all.length, _visibleCount),
                    ),
                  ),
                ),
              if (all.length > _visibleCount)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    child: Center(
                      child: TextButton.icon(
                        onPressed: () =>
                            setState(() => _visibleCount += 10),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Ver 10 más'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: cs.outlineVariant),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: Gap(100)),
            ],
          );
        },
      ),
    );
  }
}

// ── Small Summary Chip ────────────────────────────────────────────────────────
class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const Gap(6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filter Chip ───────────────────────────────────────────────────────────────
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? cs.onPrimary : cs.onSurfaceVariant,
            ),
            const Gap(6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? cs.onPrimary : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Premium Client CRM Card ───────────────────────────────────────────────────
class _ClientCrmCard extends StatefulWidget {
  const _ClientCrmCard({
    required this.stat,
    required this.rank,
    required this.history,
  });
  final _ClientStats stat;
  final int rank;
  final List<LoyaltyTransaction> history;

  @override
  State<_ClientCrmCard> createState() => _ClientCrmCardState();
}

class _ClientCrmCardState extends State<_ClientCrmCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final colorIndex = widget.stat.clientId.hashCode.abs() % Colors.primaries.length;
    final avatarColor = Colors.primaries[colorIndex];
    final balance = widget.stat.totalPointsEarned - widget.stat.totalPointsRedeemed;

    // Map total earned points to the global tier system
    final tier = ClientTier.fromPoints(widget.stat.totalPointsEarned);

    // Points retention percentage
    final retention = widget.stat.totalPointsEarned > 0
        ? (balance / widget.stat.totalPointsEarned).clamp(0.0, 1.0)
        : 0.0;

    // Rank decoration
    Color rankColor = cs.outline;
    Color rankBg = cs.surfaceContainerHighest;
    if (widget.rank == 1) {
      rankColor = const Color(0xFFFFB300);
      rankBg = const Color(0xFFFFECB3);
    } else if (widget.rank == 2) {
      rankColor = const Color(0xFF90A4AE);
      rankBg = const Color(0xFFECEFF1);
    } else if (widget.rank == 3) {
      rankColor = const Color(0xFFB87333);
      rankBg = const Color(0xFFFBE9E7);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.fastOutSlowIn,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _isExpanded
                    ? cs.primary.withAlpha(80)
                    : cs.outlineVariant.withAlpha(50),
                width: _isExpanded ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: avatarColor.withAlpha(_isExpanded ? 30 : 12),
                  blurRadius: _isExpanded ? 30 : 20,
                  offset: Offset(0, _isExpanded ? 12 : 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──────────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      // Avatar
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [avatarColor.shade400, avatarColor.shade700],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            widget.stat.clientId.isNotEmpty
                                ? widget.stat.clientId.substring(0, 1).toUpperCase()
                                : '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ),
                      const Gap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _displayName(widget.stat.clientId),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Gap(2),
                            Row(
                              children: [
                                Icon(
                                  _tierIcon(tier),
                                  size: 13,
                                  color: _tierColor(tier),
                                ),
                                const Gap(4),
                                Text(
                                  tier.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _tierColor(tier),
                                  ),
                                ),
                                const Gap(8),
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 12,
                                  color: cs.outline,
                                ),
                                const Gap(3),
                                Text(
                                  _formatDate(widget.stat.lastVisit),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: cs.outline,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Space for medal
                      const Gap(40),
                    ],
                  ),
                ),

                // ── Metrics Row ──────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      _MetricPill(
                        label: 'Visitas',
                        value: '${widget.stat.earnVisits}',
                        icon: Icons.storefront_rounded,
                        color: cs.primary,
                      ),
                      const Gap(8),
                      _MetricPill(
                        label: 'Canjes',
                        value: '${widget.stat.redeemVisits}',
                        icon: Icons.card_giftcard_rounded,
                        color: AppColors.success,
                      ),
                      const Gap(8),
                      _MetricPill(
                        label: 'Balance',
                        value: '$balance pts',
                        icon: Icons.stars_rounded,
                        color: AppColors.accent,
                        flex: 2,
                      ),
                    ],
                  ),
                ),

                if (_isExpanded) ...[
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.history_rounded, size: 16, color: cs.primary),
                            const Gap(8),
                            Text(
                              'Historial Reciente',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const Gap(12),
                        ...widget.history.take(5).map((tx) {
                          final isRedeem = tx.type == TransactionType.redeem;
                          final isSurprise = tx.type == TransactionType.surprise;

                          Color bgColor = Colors.blue.withAlpha(20);
                          Color iconColor = Colors.blue;
                          IconData icon = Icons.add_circle_outline;
                          String text = 'Obtuvo ${tx.points} sellos';

                          if (isRedeem) {
                            bgColor = Colors.green.withAlpha(20);
                            iconColor = Colors.green;
                            icon = Icons.redeem_rounded;
                            text = 'Canjeó recompensa (-${tx.points} pts)';
                          } else if (isSurprise) {
                            bgColor = Colors.purple.withAlpha(20);
                            iconColor = Colors.purple;
                            icon = Icons.auto_awesome_rounded;
                            text = 'Recibió regalo sorpresa 🎁';
                          }

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: bgColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Icon(icon, size: 14, color: iconColor),
                                ),
                                const Gap(12),
                                Expanded(
                                  child: Text(
                                    text,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                const Gap(8),
                                Text(
                                  _formatDate(tx.timestamp),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.outline,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],

                // ── Retention Bar ────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Retención de Puntos',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.outline,
                            ),
                          ),
                          Text(
                            '${(retention * 100).toInt()}%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: avatarColor,
                            ),
                          ),
                        ],
                      ),
                      const Gap(6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: retention,
                          minHeight: 7,
                          backgroundColor: cs.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(avatarColor),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // ── Pop-out Medal ──
        Positioned(
          top: -10,
          right: 4,
          child: _buildRankBadge(widget.rank, rankBg, rankColor),
        ),
      ],
    );
  }

  Widget _buildRankBadge(int rank, Color rankBg, Color rankColor) {
    if (rank <= 3) {
      final medal = rank == 1 ? '🥇' : (rank == 2 ? '🥈' : '🥉');
      return Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: rankBg,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: rankColor.withAlpha(40),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          medal,
          style: const TextStyle(fontSize: 22),
        ),
      );
    }
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: rankBg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '#$rank',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: rankColor,
        ),
      ),
    );
  }

  String _displayName(String clientId) {
    if (clientId.contains('@')) {
      final parts = clientId.split('@');
      final namePart = parts[0];
      final domainPart = parts[1];
      final maskedName = namePart.length > 2
          ? '${namePart.substring(0, 1)}***${namePart.substring(namePart.length - 1)}'
          : '***';
      final maskedDomain = domainPart.length > 4
          ? '${domainPart.substring(0, 1)}***${domainPart.substring(domainPart.length - 1)}'
          : '***';
      return '$maskedName@$maskedDomain';
    }

    if (clientId.length >= 8 && RegExp(r'^[0-9]+$').hasMatch(clientId)) {
      // Likely a phone number
      return '${clientId.substring(0, 3)}****${clientId.substring(clientId.length - 2)}';
    }

    final match = RegExp(r'([a-zA-Z]+)([0-9]+)').firstMatch(clientId);
    if (match != null) {
      final raw = match.group(1)!;
      return '${raw[0].toUpperCase()}${raw.substring(1).toLowerCase()} ${match.group(2)}';
    }
    return 'Cliente ${clientId.length >= 6 ? clientId.substring(0, 6).toUpperCase() : clientId.toUpperCase()}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) return 'Hoy';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays}d';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  Color _tierColor(ClientTier tier) {
    switch (tier) {
      case ClientTier.legend:
        return const Color(0xFFFF6F00);
      case ClientTier.diamond:
        return const Color(0xFF9C27B0);
      case ClientTier.platinum:
        return const Color(0xFF00BCD4);
      case ClientTier.gold:
        return const Color(0xFFFFB300);
      case ClientTier.silver:
        return const Color(0xFF26A69A);
      case ClientTier.bronze:
        return const Color(0xFF78909C);
    }
  }

  IconData _tierIcon(ClientTier tier) {
    switch (tier) {
      case ClientTier.legend:
        return Icons.auto_awesome_rounded;
      case ClientTier.diamond:
        return Icons.diamond_rounded;
      case ClientTier.platinum:
        return Icons.workspace_premium_rounded;
      case ClientTier.gold:
        return Icons.star_rounded;
      case ClientTier.silver:
        return Icons.explore_rounded;
      case ClientTier.bronze:
        return Icons.person_outline_rounded;
    }
  }
}

// ── Compact Metric Pill ───────────────────────────────────────────────────────
class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.flex = 1,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final int flex;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withAlpha(18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: color),
                const Gap(4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: color.withAlpha(200),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Gap(3),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data Model ────────────────────────────────────────────────────────────────
class _ClientStats {
  _ClientStats({required this.clientId});
  final String clientId;
  int totalPointsEarned = 0;
  int totalPointsRedeemed = 0;
  int earnVisits = 0;
  int redeemVisits = 0;
  DateTime? lastVisit;
}
