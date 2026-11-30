import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ingatin/core/utils/local_cache.dart';
import 'package:ingatin/features/setting/providers/theme_provider.dart';

void main() {
  test('LocalCache menyimpan, membaca, dan menghapus cache kecuali theme_mode',
      () async {
    SharedPreferences.setMockInitialValues({
      ThemeProvider.themeModeKey: 'dark',
    });

    await LocalCache.saveList(LocalCache.tugasKey, [
      {
        'id': '1',
        'judul': 'Tugas 1',
        'matkul': 'Mobile',
        'tipe': 'individu',
        'link': null,
        'deadline': '2026-12-01T10:00:00.000Z',
        'selesai': false,
      },
    ]);

    final loaded = await LocalCache.loadList(LocalCache.tugasKey);
    expect(loaded, isNotNull);
    expect(loaded!.length, 1);
    expect(loaded.first['judul'], 'Tugas 1');
    expect(await LocalCache.getUpdatedAt(), isNotNull);

    await LocalCache.clearAll();

    expect(await LocalCache.loadList(LocalCache.tugasKey), isNull);
    expect(await LocalCache.getUpdatedAt(), isNull);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ThemeProvider.themeModeKey), 'dark');
  });
}
