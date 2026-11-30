import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'features/setting/providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final themeProvider = ThemeProvider();
  await themeProvider.loadThemeMode();

  final isConfigured = Env.isSupabaseConfigured;
  if (isConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  }

  runApp(
    IngatinApp(
      isConfigured: isConfigured,
      themeProvider: themeProvider,
    ),
  );
}
