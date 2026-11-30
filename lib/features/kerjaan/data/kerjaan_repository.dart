import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import 'kerjaan_model.dart';

/// Repository untuk operasi CRUD tabel `kerjaan` di Supabase.
class KerjaanRepository {
  KerjaanRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? supabase;

  static const String _table = 'kerjaan';

  Future<List<Kerjaan>> fetchAll() async {
    final rows = await _supabase
        .from(_table)
        .select()
        .order('deadline', ascending: true);
    return rows.map<Kerjaan>(Kerjaan.fromJson).toList();
  }

  Future<Kerjaan> create(Kerjaan kerjaan) async {
    final row = await _supabase
        .from(_table)
        .insert(kerjaan.toPayload())
        .select()
        .single();
    return Kerjaan.fromJson(row);
  }

  Future<Kerjaan> update(Kerjaan kerjaan) async {
    final row = await _supabase
        .from(_table)
        .update(kerjaan.toPayload())
        .eq('id', kerjaan.id)
        .select()
        .single();
    return Kerjaan.fromJson(row);
  }

  Future<Kerjaan> setSelesai(String id, bool selesai) async {
    final row = await _supabase
        .from(_table)
        .update({'selesai': selesai})
        .eq('id', id)
        .select()
        .single();
    return Kerjaan.fromJson(row);
  }

  Future<void> delete(String id) async {
    await _supabase.from(_table).delete().eq('id', id);
  }
}
