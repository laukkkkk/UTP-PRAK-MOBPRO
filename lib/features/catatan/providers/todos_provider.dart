import 'package:material_ui/material_ui.dart';

import '../../../core/utils/local_cache.dart';
import '../data/todo_model.dart';
import '../data/todo_repository.dart';

/// Provider state untuk mengelola daftar to-do dengan dukungan cache offline.
class TodosProvider extends ChangeNotifier {
  TodosProvider([this._repository]);

  TodoRepository? _repository;
  TodoRepository get _repo => _repository ??= TodoRepository();

  List<Todo> _items = [];
  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;

  List<Todo> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  Future<void> _saveCache() async {
    await LocalCache.saveList(
      LocalCache.todosKey,
      _items.map((item) => item.toJson()).toList(),
    );
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repo.fetchAll();
      _items = _sortedTodos(fetched);
      _isOffline = false;
      await _saveCache();
    } catch (_) {
      final cached = await LocalCache.loadList(LocalCache.todosKey);
      if (cached != null) {
        _items = _sortedTodos(cached.map(Todo.fromJson).toList());
        _isOffline = true;
        _errorMessage = null;
      } else {
        _isOffline = false;
        _errorMessage = 'Gagal memuat daftar to-do. Periksa koneksi Anda.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> tambah(String isi) async {
    _errorMessage = null;
    try {
      final draft = Todo(
        id: '',
        isi: isi.trim(),
        selesai: false,
        createdAt: DateTime.now(),
      );
      final created = await _repo.create(draft);
      _items = _sortedTodos([created, ..._items]);
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan to-do. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> ubah(Todo todo, String isi) async {
    _errorMessage = null;
    try {
      final updated = await _repo.update(todo.copyWith(isi: isi.trim()));
      _items = _sortedTodos(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui to-do. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleSelesai(Todo todo) async {
    _errorMessage = null;
    final targetSelesai = !todo.selesai;
    try {
      final updated = await _repo.setSelesai(todo.id, targetSelesai);
      _items = _sortedTodos(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal mengubah status to-do. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> hapus(String id) async {
    _errorMessage = null;
    try {
      await _repo.delete(id);
      _items = _items.where((item) => item.id != id).toList();
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menghapus to-do. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  static List<Todo> _sortedTodos(List<Todo> list) {
    final copy = List<Todo>.from(list);
    copy.sort((a, b) {
      if (a.selesai != b.selesai) {
        return a.selesai ? 1 : -1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }
}
