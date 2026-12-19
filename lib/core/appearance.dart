import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark, or follow the phone. Saved on this phone only.
class Appearance {
  Appearance._();

  static const _key = 'themeMode';

  /// The current choice; the app rebuilds when it changes.
  static final mode = ValueNotifier<ThemeMode>(ThemeMode.system);

  /// Reads the saved choice. Call once before the app starts.
  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      mode.value = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      // Storage unavailable: just follow the phone.
    }
  }

  static Future<void> set(ThemeMode value) async {
    mode.value = value;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, value.name);
    } catch (_) {
      // The choice still applies until the app closes.
    }
  }

  static String label(ThemeMode m) => switch (m) {
        ThemeMode.system => 'Same as phone',
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
      };

  static IconData icon(ThemeMode m) => switch (m) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };
}

/// Bottom sheet to choose the appearance. The app changes as you tap.
Future<void> showAppearanceSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: Appearance.mode,
          builder: (context, current, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text('Appearance',
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              for (final m in ThemeMode.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Icon(Appearance.icon(m)),
                  title: Text(Appearance.label(m)),
                  subtitle: m == ThemeMode.system
                      ? const Text('Switches with your phone\'s dark theme')
                      : null,
                  trailing: m == current
                      ? Icon(Icons.check_rounded,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  selected: m == current,
                  onTap: () => Appearance.set(m),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
