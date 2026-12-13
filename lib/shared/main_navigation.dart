import 'package:material_ui/material_ui.dart';

import '../features/converter/screens/converter_screen.dart';
import '../features/home/presentation/home_page.dart';
import '../features/library/presentation/library_page.dart';
import '../features/player/widgets/mini_player_bar.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/transcription/presentation/transcription_page.dart';
import 'models/app_section.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  static const _sections = [
    AppSection.home,
    AppSection.library,
    AppSection.converter,
    AppSection.transcription,
  ];

  late final List<Widget> _pages = [
    HomePage(onOpenSection: _openSection),
    const LibraryPage(),
    const ConverterScreen(),
    const TranscriptionPage(),
  ];

  void _openSection(AppSection section) {
    setState(() => _selectedIndex = _sections.indexOf(section));
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          themeMode: widget.themeMode,
          onThemeModeChanged: widget.onThemeModeChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final section = _sections[_selectedIndex];
    return Scaffold(
      appBar: _selectedIndex == 0
          ? AppBar(
              title: const Text('VozTexto AI'),
              actions: [
                IconButton(
                  tooltip: 'Definições',
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            )
          : AppBar(
              title: Text(section.title),
              actions: [
                IconButton(
                  tooltip: 'Definições',
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayerBar(),
          NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: [
              for (final destination in _sections)
                NavigationDestination(
                  icon: Icon(destination.icon),
                  label: destination.title,
                  tooltip: destination.title,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
