import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import 'tugas_model.dart';

/// Repository untuk operasi CRUD tabel `tugas` di Supabase.
class TugasRepository {
  TugasRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? supabase;

  static const String _table = 'tugas';

  Future<List<Tugas>> fetchAll() async {
    final rows = await _supabase
        .from(_table)
        .select()
        .order('deadline', ascending: true);
    return rows.map<Tugas>(Tugas.fromJson).toList();
  }

  Future<Tugas> create(Tugas tugas) async {
    final row = await _supabase
        .from(_table)
        .insert(tugas.toPayload())
        .select()
        .single();
    return Tugas.fromJson(row);
  }

  Future<Tugas> update(Tugas tugas) async {
    final row = await _supabase
        .from(_table)
        .update(tugas.toPayload())
        .eq('id', tugas.id)
        .select()
        .single();
    return Tugas.fromJson(row);
  }

  Future<Tugas> setSelesai(String id, bool selesai) async {
    final row = await _supabase
        .from(_table)
        .update({'selesai': selesai})
        .eq('id', id)
        .select()
        .single();
    return Tugas.fromJson(row);
  }

  Future<void> delete(String id) async {
    await _supabase.from(_table).delete().eq('id', id);
  }
}
