import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import 'note_model.dart';

/// Repository untuk operasi CRUD tabel `notes` di Supabase.
class NoteRepository {
  NoteRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? supabase;

  static const String _table = 'notes';

  Future<List<Note>> fetchAll() async {
    final rows = await _supabase
        .from(_table)
        .select()
        .order('created_at', ascending: false);
    return rows.map<Note>(Note.fromJson).toList();
  }

  Future<Note> create(Note note) async {
    final row = await _supabase
        .from(_table)
        .insert(note.toPayload())
        .select()
        .single();
    return Note.fromJson(row);
  }

  Future<Note> update(Note note) async {
    final row = await _supabase
        .from(_table)
        .update(note.toPayload())
        .eq('id', note.id)
        .select()
        .single();
    return Note.fromJson(row);
  }

  Future<void> delete(String id) async {
    await _supabase.from(_table).delete().eq('id', id);
  }
}
