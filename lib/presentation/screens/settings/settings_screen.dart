import 'package:fidelidapp/presentation/viewmodels/settings/theme_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:url_launcher/url_launcher.dart';

/// App settings screen — theme, notifications, legal links.
class SettingsScreen extends ConsumerWidget {
  /// Creates [SettingsScreen].
  const SettingsScreen({super.key});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Appearance ────────────────────────────────────────────────
          const _SectionHeader(label: 'Apariencia'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Tema'),
                  subtitle: Text(_themeModeLabel(themeMode)),
                  trailing: DropdownButton<ThemeMode>(
                    value: themeMode,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text('Auto'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text('Claro'),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text('Oscuro'),
                      ),
                    ],
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(themeProvider.notifier).setTheme(mode);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const Gap(20),

          // ── Notifications ─────────────────────────────────────────────
          const _SectionHeader(label: 'Notificaciones'),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('Puntos acumulados'),
                  subtitle: const Text('Cuando ganes puntos'),
                  value: true,
                  onChanged: (_) {
                    // Logic pending API integration
                  },
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: const Icon(Icons.card_giftcard_outlined),
                  title: const Text('Recompensas disponibles'),
                  subtitle: const Text('Nuevas recompensas en tus programas'),
                  value: true,
                  onChanged: (_) {
                    // Logic pending API integration
                  },
                ),
              ],
            ),
          ),
          const Gap(20),

          // ── Legal ─────────────────────────────────────────────────────
          const _SectionHeader(label: 'Legal'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Política de Privacidad'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _launchUrl('https://fidelidapp.com/privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Términos y Condiciones'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _launchUrl('https://fidelidapp.com/terms'),
                ),
              ],
            ),
          ),
          const Gap(20),

          // ── App Version ──────────────────────────────────────────
          Center(child: Text('FidelidApp v1.0.0', style: textTheme.labelSmall)),
        ],
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'Claro',
    ThemeMode.dark => 'Oscuro',
    ThemeMode.system => 'Automático',
  };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}
