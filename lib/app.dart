import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/catatan/providers/notes_provider.dart';
import 'features/catatan/providers/todos_provider.dart';
import 'features/kerjaan/providers/kerjaan_provider.dart';
import 'features/setting/providers/theme_provider.dart';
import 'features/tugas/providers/tugas_provider.dart';
import 'shell/main_shell.dart';

class IngatinApp extends StatelessWidget {
  const IngatinApp({
    super.key,
    this.isConfigured = true,
    this.themeProvider,
    this.authProvider,
    this.tugasProvider,
    this.kerjaanProvider,
    this.notesProvider,
    this.todosProvider,
  });

  final bool isConfigured;
  final ThemeProvider? themeProvider;
  final AuthProvider? authProvider;
  final TugasProvider? tugasProvider;
  final KerjaanProvider? kerjaanProvider;
  final NotesProvider? notesProvider;
  final TodosProvider? todosProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (themeProvider != null)
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider!)
        else
          ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(listenAuthChanges: isConfigured),
          ),
        if (tugasProvider != null)
          ChangeNotifierProvider<TugasProvider>.value(value: tugasProvider!)
        else
          ChangeNotifierProvider<TugasProvider>(create: (_) => TugasProvider()),
        if (kerjaanProvider != null)
          ChangeNotifierProvider<KerjaanProvider>.value(value: kerjaanProvider!)
        else
          ChangeNotifierProvider<KerjaanProvider>(
            create: (_) => KerjaanProvider(),
          ),
        if (notesProvider != null)
          ChangeNotifierProvider<NotesProvider>.value(value: notesProvider!)
        else
          ChangeNotifierProvider<NotesProvider>(create: (_) => NotesProvider()),
        if (todosProvider != null)
          ChangeNotifierProvider<TodosProvider>.value(value: todosProvider!)
        else
          ChangeNotifierProvider<TodosProvider>(create: (_) => TodosProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'Ingatin',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: theme.themeMode,
            home: isConfigured
                ? const AuthGate()
                : const _ConfigErrorScreen(),
          );
        },
      ),
    );
  }
}

/// Mengarahkan user ke LoginPage jika belum masuk, atau MainShell jika sudah masuk.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.select<AuthProvider, bool>(
      (auth) => auth.isAuthenticated,
    );

    if (!isAuthenticated) {
      return const LoginPage();
    }

    return const MainShell();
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
