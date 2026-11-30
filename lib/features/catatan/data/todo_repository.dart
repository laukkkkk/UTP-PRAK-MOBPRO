import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import 'todo_model.dart';

/// Repository untuk operasi CRUD tabel `todos` di Supabase.
class TodoRepository {
  TodoRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? supabase;

  static const String _table = 'todos';

  Future<List<Todo>> fetchAll() async {
    final rows = await _supabase
        .from(_table)
        .select()
        .order('created_at', ascending: false);
    return rows.map<Todo>(Todo.fromJson).toList();
  }

  Future<Todo> create(Todo todo) async {
    final row = await _supabase
        .from(_table)
        .insert(todo.toPayload())
        .select()
        .single();
    return Todo.fromJson(row);
  }

  Future<Todo> update(Todo todo) async {
    final row = await _supabase
        .from(_table)
        .update(todo.toPayload())
        .eq('id', todo.id)
        .select()
        .single();
    return Todo.fromJson(row);
  }

  Future<Todo> setSelesai(String id, bool selesai) async {
    final row = await _supabase
        .from(_table)
        .update({'selesai': selesai})
        .eq('id', id)
        .select()
        .single();
    return Todo.fromJson(row);
  }

  Future<void> delete(String id) async {
    await _supabase.from(_table).delete().eq('id', id);
  }
}
