import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../club_theme.dart';
import '../core/app_appearance.dart';
import '../data/local_json_database.dart';
import '../widgets/club_widgets.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({
    super.key,
    required this.appearance,
    required this.onAppearanceChanged,
  });

  final AppAppearance appearance;
  final Future<void> Function(AppAppearance) onAppearanceChanged;

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  late AppAppearance _appearance = widget.appearance;
  bool _saving = false;

  Future<void> _apply(AppAppearance appearance) async {
    setState(() {
      _appearance = appearance;
      _saving = true;
    });
    try {
      await widget.onAppearanceChanged(appearance);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not save settings. Please try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 20),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const ClubPageHeading(
              title: 'Your clubhouse',
              subtitle: 'Personalize how Fearless Falcons looks and feels.',
            ),
            const SizedBox(height: 20),
            _SettingsSection(
              title: 'Color theme',
              subtitle: 'Choose an accent palette for app controls.',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ClubThemeVariant.values.map((variant) {
                  final selected = _appearance.themeVariant == variant;
                  final color = _themeColor(variant);
                  return ChoiceChip(
                    key: ValueKey('theme-${variant.name}'),
                    avatar: CircleAvatar(
                      radius: 8,
                      backgroundColor: color,
                    ),
                    label: Text(_themeLabel(variant)),
                    selected: selected,
                    onSelected: (_) => _apply(
                      _appearance.copyWith(themeVariant: variant),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              title: 'Theme mode',
              subtitle: 'Follow your device or choose light/dark appearance.',
              child: SegmentedButton<ThemeMode>(
                key: const ValueKey('theme-mode-selector'),
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.settings_suggest_outlined),
                    label: Text('System'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('Dark'),
                  ),
                ],
                selected: {_appearance.themeMode},
                onSelectionChanged: (values) => _apply(
                  _appearance.copyWith(themeMode: values.first),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              title: 'Font style',
              subtitle: 'Use a built-in style; no font download is needed.',
              child: DropdownButtonFormField<ClubFont>(
                key: const ValueKey('font-selector'),
                initialValue: _appearance.font,
                decoration: const InputDecoration(
                  labelText: 'Font family',
                  border: OutlineInputBorder(),
                ),
                items: ClubFont.values
                    .map(
                      (font) => DropdownMenuItem(
                        value: font,
                        child: Text(_fontLabel(font)),
                      ),
                    )
                    .toList(),
                onChanged: (font) {
                  if (font != null) {
                    _apply(_appearance.copyWith(font: font));
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              title: 'Text size',
              subtitle: 'Adjust text across the app.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('A'),
                      Expanded(
                        child: Slider(
                          key: const ValueKey('text-scale-slider'),
                          min: 0.85,
                          max: 1.3,
                          divisions: 9,
                          value: _appearance.textScale,
                          label: '${(_appearance.textScale * 100).round()}%',
                          onChanged: (scale) => setState(
                            () => _appearance =
                                _appearance.copyWith(textScale: scale),
                          ),
                          onChangeEnd: (scale) => _apply(
                            _appearance.copyWith(textScale: scale),
                          ),
                        ),
                      ),
                      const Text(
                        'A',
                        style: TextStyle(fontSize: 20),
                      ),
                    ],
                  ),
                  Text(
                    'Preview text · ${(_appearance.textScale * 100).round()}%',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _BrandingPreview(),
            const SizedBox(height: 14),
            _UpdatesSection(),
            const SizedBox(height: 14),
            _DataManagementSection(),
          ],
        ),
      ),
    );
  }

  static Color _themeColor(ClubThemeVariant variant) => switch (variant) {
        ClubThemeVariant.classic => ClubColors.green,
        ClubThemeVariant.forest => ClubColors.ink,
        ClubThemeVariant.ocean => const Color(0xFF25658A),
      };

  static String _themeLabel(ClubThemeVariant variant) => switch (variant) {
        ClubThemeVariant.classic => 'Falcons',
        ClubThemeVariant.forest => 'Forest',
        ClubThemeVariant.ocean => 'Ocean',
      };

  static String _fontLabel(ClubFont font) => switch (font) {
        ClubFont.system => 'System',
        ClubFont.serif => 'Serif',
        ClubFont.monospace => 'Monospace',
      };
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _BrandingPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _SettingsSection(
      title: 'App branding & assets',
      subtitle: 'Official Fearless Falcons logo, wordmark, and score sheet artwork.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/main_logo_512.png',
                  key: const ValueKey('settings-app-icon-preview'),
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  semanticLabel: 'Fearless Falcons app icon',
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/fearless_falcons_app_icon.jpg',
                    key: const ValueKey('settings-app-icon-preview'),
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fearless Falcons App Logo',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '512x512 rounded launcher artwork',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: ClubColors.ink,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.asset(
              'assets/images/wordmark.png',
              height: 36,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Score Sheet Visuals',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/score_sheet_light.png',
                        height: 120,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Light Mode',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/score_sheet_dark.png',
                        height: 120,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dark Mode',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UpdatesSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _SettingsSection(
      title: 'App updates & releases',
      subtitle: 'Check for the latest version and download updates from GitHub.',
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () async {
            const url = 'https://github.com/nextfrontender/scorepad/releases';
            if (await canLaunchUrlString(url)) {
              await launchUrlString(url, mode: LaunchMode.externalApplication);
            } else {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not open GitHub releases page.'),
                  ),
                );
              }
            }
          },
          icon: const Icon(Icons.system_update_rounded),
          label: const Text('Check for Updates on GitHub'),
        ),
      ),
    );
  }
}

class _DataManagementSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _SettingsSection(
      title: 'Data & Local Storage',
      subtitle:
          'All scoring, team, and player data is saved permanently on this device until deleted.',
      child: Column(
        children: [
          OutlinedButton.icon(
            onPressed: () => _showClearDataDialog(context),
            icon: const Icon(Icons.delete_forever_rounded,
                color: ClubColors.red),
            label: const Text('Clear Local Match History',
                style: TextStyle(color: ClubColors.red)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: ClubColors.red),
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showClearDataDialog(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear All Saved Matches?'),
        content: const Text(
          'This will permanently delete all completed match scorecards saved locally on this device. Team rosters and appearance settings will be preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: ClubColors.red),
            child: const Text('Clear Data'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      final db = await LocalJsonDatabase.open();
      final records = await db.readAll('fixtures');
      for (final record in records) {
        final id = record['id'] as String?;
        if (id != null) {
          await db.delete('fixtures', id);
        }
      }
      await db.delete('matches', 'active');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All local match data deleted permanently.'),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error clearing data: $error')),
        );
      }
    }
  }
}
