import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/setting/providers/theme_provider.dart';

class IngatinApp extends StatelessWidget {
  const IngatinApp({
    super.key,
    this.isConfigured = true,
    this.themeProvider,
  });

  final bool isConfigured;
  final ThemeProvider? themeProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (themeProvider != null)
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider!)
        else
          ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'Ingatin',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: theme.themeMode,
            home: isConfigured
                ? const _PlaceholderHomeScreen()
                : const _ConfigErrorScreen(),
          );
        },
      ),
    );
  }
}

class _PlaceholderHomeScreen extends StatelessWidget {
  const _PlaceholderHomeScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingatin'),
      ),
      body: const Center(
        child: Text('Ingatin'),
      ),
    );
  }
}

class _ConfigErrorScreen extends StatelessWidget {
  const _ConfigErrorScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Konfigurasi belum diisi. Salin env.example.json menjadi env.json.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
