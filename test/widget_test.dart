import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ingatin/app.dart';
import 'package:ingatin/core/theme/app_theme.dart';
import 'package:ingatin/features/auth/presentation/login_page.dart';
import 'package:ingatin/features/auth/providers/auth_provider.dart';
import 'package:ingatin/features/setting/providers/theme_provider.dart';
import 'package:ingatin/shell/main_shell.dart';

void main() {
  testWidgets('AuthGate menampilkan LoginPage saat belum login',
      (WidgetTester tester) async {
    final authProvider = AuthProvider(listenAuthChanges: false);

    await tester.pumpWidget(IngatinApp(authProvider: authProvider));

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Ingatin'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('LoginPage memvalidasi email dan password kosong',
      (WidgetTester tester) async {
    final authProvider = AuthProvider(listenAuthChanges: false);

    await tester.pumpWidget(IngatinApp(authProvider: authProvider));

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('Menampilkan pesan error saat konfigurasi env kosong',
      (WidgetTester tester) async {
    await tester.pumpWidget(const IngatinApp(isConfigured: false));

    expect(
      find.text(
        'Konfigurasi belum diisi. Salin env.example.json menjadi env.json.',
      ),
      findsOneWidget,
    );
  });

  test('ThemeProvider memuat dan menyimpan theme_mode ke SharedPreferences',
      () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});

    final provider = ThemeProvider();
    await provider.loadThemeMode();
    expect(provider.themeMode, ThemeMode.dark);

    await provider.setThemeMode(ThemeMode.light);
    expect(provider.themeMode, ThemeMode.light);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'light');
  });

  testWidgets('IngatinApp memperbarui ThemeMode saat ThemeProvider berubah',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider();
    final authProvider = AuthProvider(listenAuthChanges: false);

    await tester.pumpWidget(
      IngatinApp(
        themeProvider: themeProvider,
        authProvider: authProvider,
      ),
    );

    MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.system);

    await themeProvider.setThemeMode(ThemeMode.dark);
    await tester.pump();

    app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('MainShell memiliki 5 tab NavigationBar dan IndexedStack',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const MainShell(),
      ),
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(IndexedStack), findsOneWidget);
    expect(find.text('Halaman Dashboard'), findsOneWidget);

    await tester.tap(find.text('Tugas').last);
    await tester.pump();
    expect(find.text('Halaman Tugas'), findsOneWidget);

    await tester.tap(find.text('Kerjaan').last);
    await tester.pump();
    expect(find.text('Halaman Kerjaan'), findsOneWidget);

    await tester.tap(find.text('Catatan').last);
    await tester.pump();
    expect(find.text('Halaman Catatan'), findsOneWidget);

    await tester.tap(find.text('Setting').last);
    await tester.pump();
    expect(find.text('Halaman Setting'), findsOneWidget);
  });
}
