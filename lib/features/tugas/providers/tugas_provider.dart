import 'package:material_ui/material_ui.dart';

import '../../../core/utils/local_cache.dart';
import '../data/tugas_model.dart';
import '../data/tugas_repository.dart';

/// Provider state untuk mengelola daftar tugas kuliah dengan dukungan cache offline.
class TugasProvider extends ChangeNotifier {
  TugasProvider([this._repository]);

  TugasRepository? _repository;
  TugasRepository get _repo => _repository ??= TugasRepository();

  List<Tugas> _items = [];
  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;

  List<Tugas> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  List<Tugas> get belumSelesai =>
      _items.where((item) => !item.selesai).toList(growable: false);

  List<Tugas> get selesai =>
      _items.where((item) => item.selesai).toList(growable: false);

  Future<void> _saveCache() async {
    await LocalCache.saveList(
      LocalCache.tugasKey,
      _items.map((item) => item.toJson()).toList(),
    );
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repo.fetchAll();
      _items = _sortedByDeadline(fetched);
      _isOffline = false;
      await _saveCache();
    } catch (_) {
      final cached = await LocalCache.loadList(LocalCache.tugasKey);
      if (cached != null) {
        _items = _sortedByDeadline(cached.map(Tugas.fromJson).toList());
        _isOffline = true;
        _errorMessage = null;
      } else {
        _isOffline = false;
        _errorMessage = 'Gagal memuat daftar tugas. Periksa koneksi Anda.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> tambah(Tugas tugas) async {
    _errorMessage = null;
    try {
      final created = await _repo.create(tugas);
      _items = _sortedByDeadline([..._items, created]);
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan tugas. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> ubah(Tugas tugas) async {
    _errorMessage = null;
    try {
      final updated = await _repo.update(tugas);
      _items = _sortedByDeadline(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui tugas. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleSelesai(Tugas tugas) async {
    _errorMessage = null;
    final targetSelesai = !tugas.selesai;
    try {
      final updated = await _repo.setSelesai(tugas.id, targetSelesai);
      _items = _sortedByDeadline(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal mengubah status tugas. Butuh koneksi internet.';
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
      _errorMessage = 'Gagal menghapus tugas. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  static List<Tugas> _sortedByDeadline(List<Tugas> list) {
    final copy = List<Tugas>.from(list);
    copy.sort((a, b) => a.deadline.compareTo(b.deadline));
    return copy;
  }
}
