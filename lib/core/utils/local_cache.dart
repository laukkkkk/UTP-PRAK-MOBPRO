import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Utilitas cache lokal berbasis SharedPreferences untuk mode offline.
class LocalCache {
  const LocalCache._();

  static const String tugasKey = 'cache_tugas';
  static const String kerjaanKey = 'cache_kerjaan';
  static const String notesKey = 'cache_notes';
  static const String todosKey = 'cache_todos';
  static const String updatedAtKey = 'cache_updated_at';

  static const List<String> allCacheKeys = [
    tugasKey,
    kerjaanKey,
    notesKey,
    todosKey,
    updatedAtKey,
  ];

  /// Menyimpan daftar JSON ke [key] dan memperbarui `cache_updated_at`.
  static Future<void> saveList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
    await prefs.setString(updatedAtKey, DateTime.now().toUtc().toIso8601String());
  }

  /// Membaca daftar JSON dari [key]. Mengembalikan `null` jika belum ada atau rusak.
  static Future<List<Map<String, dynamic>>?> loadList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Membaca waktu terakhir cache diperbarui.
  static Future<DateTime?> getUpdatedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(updatedAtKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  /// Menghapus seluruh data cache tanpa menghapus pengaturan tema (`theme_mode`).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in allCacheKeys) {
      await prefs.remove(key);
    }
  }
}
