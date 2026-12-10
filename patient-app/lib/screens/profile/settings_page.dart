import 'package:flutter/material.dart';

import '../../services/app_state.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _dailyReminders = true;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final isDark = state.themeMode == ThemeMode.dark;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              state.tr('الإعدادات', 'Settings'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _sectionTitle(state.tr('المظهر', 'Appearance')),
                SwitchListTile(
                  value: isDark,
                  onChanged: state.setThemeMode,
                  title: Text(
                    state.tr('الوضع الليلي', 'Dark mode'),
                    style: TextStyle(fontSize: 18),
                  ),
                  secondary: const Icon(Icons.dark_mode_outlined),
                ),
                const Divider(),
                _sectionTitle(state.tr('اللغة', 'Language')),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'ar', label: Text('العربية')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {state.locale.languageCode},
                    onSelectionChanged: (values) =>
                        state.setLocale(values.first),
                  ),
                ),
                const Divider(),
                _sectionTitle(state.tr('التنبيهات', 'Notifications')),
                SwitchListTile(
                  value: _dailyReminders,
                  onChanged: (v) => setState(() => _dailyReminders = v),
                  title: Text(
                    state.tr('التنبيهات اليومية', 'Daily reminders'),
                    style: TextStyle(fontSize: 18),
                  ),
                  secondary: const Icon(Icons.notifications_active_outlined),
                ),
                SwitchListTile(
                  value: state.soundEffectsEnabled,
                  onChanged: state.setSoundEffects,
                  title: Text(
                    state.tr('الأصوات التفاعلية', 'Sound effects'),
                    style: TextStyle(fontSize: 18),
                  ),
                  subtitle: Text(state.tr(
                    'نقرة صوتية خفيفة عند لمس عناصر التطبيق، ومنها أزرار التمارين.',
                    'Plays a soft click when you tap app controls, including exercise buttons.',
                  )),
                  secondary: const Icon(Icons.volume_up_outlined),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 16, left: 16, top: 12, bottom: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Color(0xFF159A9C),
        ),
      ),
    );
  }
}
