import 'package:material_ui/material_ui.dart';

import '../../../core/utils/local_cache.dart';
import '../data/note_model.dart';
import '../data/note_repository.dart';

/// Provider state untuk mengelola daftar catatan dengan dukungan cache offline.
class NotesProvider extends ChangeNotifier {
  NotesProvider([this._repository]);

  NoteRepository? _repository;
  NoteRepository get _repo => _repository ??= NoteRepository();

  List<Note> _items = [];
  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;

  List<Note> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  Future<void> _saveCache() async {
    await LocalCache.saveList(
      LocalCache.notesKey,
      _items.map((item) => item.toJson()).toList(),
    );
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repo.fetchAll();
      _items = _sortedNewestFirst(fetched);
      _isOffline = false;
      await _saveCache();
    } catch (_) {
      final cached = await LocalCache.loadList(LocalCache.notesKey);
      if (cached != null) {
        _items = _sortedNewestFirst(cached.map(Note.fromJson).toList());
        _isOffline = true;
        _errorMessage = null;
      } else {
        _isOffline = false;
        _errorMessage = 'Gagal memuat catatan. Periksa koneksi Anda.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> tambah(String isi) async {
    _errorMessage = null;
    try {
      final draft = Note(
        id: '',
        isi: isi.trim(),
        createdAt: DateTime.now(),
      );
      final created = await _repo.create(draft);
      _items = _sortedNewestFirst([created, ..._items]);
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan catatan. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> ubah(Note note, String isi) async {
    _errorMessage = null;
    try {
      final updated = await _repo.update(note.copyWith(isi: isi.trim()));
      _items = _sortedNewestFirst(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui catatan. Butuh koneksi internet.';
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
      _errorMessage = 'Gagal menghapus catatan. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  static List<Note> _sortedNewestFirst(List<Note> list) {
    final copy = List<Note>.from(list);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }
}
