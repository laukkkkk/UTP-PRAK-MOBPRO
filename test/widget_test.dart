import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ingatin/app.dart';
import 'package:ingatin/features/setting/providers/theme_provider.dart';

void main() {
  testWidgets('Ingatin placeholder smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const IngatinApp());

    expect(find.text('Ingatin'), findsAtLeastNWidgets(1));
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
    final provider = ThemeProvider();

    await tester.pumpWidget(IngatinApp(themeProvider: provider));

    MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.system);

    await provider.setThemeMode(ThemeMode.dark);
    await tester.pump();

    app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}
