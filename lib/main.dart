import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_theme.dart';
import 'shared/main_navigation.dart';

void main() {
  runApp(const VozTextoApp());
}

class VozTextoApp extends StatefulWidget {
  const VozTextoApp({super.key});

  @override
  State<VozTextoApp> createState() => _VozTextoAppState();
}

class _VozTextoAppState extends State<VozTextoApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance()
        .then((preferences) {
          if (!mounted) return;
          setState(
            () =>
                _themeMode = _decodeTheme(preferences.getString('theme_mode')),
          );
        })
        .catchError((Object _) {});
  }

  ThemeMode _decodeTheme(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('theme_mode', value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VozTexto AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: MainNavigation(
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
      ),
    );
  }
}
