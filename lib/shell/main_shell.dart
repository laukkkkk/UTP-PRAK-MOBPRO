import 'package:material_ui/material_ui.dart';

import '../features/catatan/presentation/catatan_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/kerjaan/presentation/kerjaan_page.dart';
import '../features/tugas/presentation/tugas_page.dart';

/// Kerangka navigasi utama Ingatin dengan 5 tab pada bottom NavigationBar.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.autoLoadTabs = true});

  final bool autoLoadTabs;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  late final List<Widget> _pages = [
    DashboardPage(onSelectTab: _selectTab),
    TugasPage(autoLoad: widget.autoLoadTabs),
    KerjaanPage(autoLoad: widget.autoLoadTabs),
    CatatanPage(autoLoad: widget.autoLoadTabs),
    const _TabPlaceholderPage(
      title: 'Setting',
      icon: Icons.settings_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment),
              label: 'Tugas',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline),
              selectedIcon: Icon(Icons.work),
              label: 'Kerjaan',
            ),
            NavigationDestination(
              icon: Icon(Icons.note_alt_outlined),
              selectedIcon: Icon(Icons.note_alt),
              label: 'Catatan',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Setting',
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPlaceholderPage extends StatelessWidget {
  const _TabPlaceholderPage({
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Halaman $title',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
