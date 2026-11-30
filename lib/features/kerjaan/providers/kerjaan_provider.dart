import 'package:material_ui/material_ui.dart';

import '../../../core/utils/local_cache.dart';
import '../data/kerjaan_model.dart';
import '../data/kerjaan_repository.dart';

/// Provider state untuk mengelola daftar kerjaan dengan dukungan cache offline.
class KerjaanProvider extends ChangeNotifier {
  KerjaanProvider([this._repository]);

  KerjaanRepository? _repository;
  KerjaanRepository get _repo => _repository ??= KerjaanRepository();

  List<Kerjaan> _items = [];
  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;

  List<Kerjaan> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  List<Kerjaan> get belumSelesai =>
      _items.where((item) => !item.selesai).toList(growable: false);

  List<Kerjaan> get selesai =>
      _items.where((item) => item.selesai).toList(growable: false);

  Future<void> _saveCache() async {
    await LocalCache.saveList(
      LocalCache.kerjaanKey,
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
      final cached = await LocalCache.loadList(LocalCache.kerjaanKey);
      if (cached != null) {
        _items = _sortedByDeadline(cached.map(Kerjaan.fromJson).toList());
        _isOffline = true;
        _errorMessage = null;
      } else {
        _isOffline = false;
        _errorMessage = 'Gagal memuat daftar kerjaan. Periksa koneksi Anda.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> tambah(Kerjaan kerjaan) async {
    _errorMessage = null;
    try {
      final created = await _repo.create(kerjaan);
      _items = _sortedByDeadline([..._items, created]);
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan kerjaan. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> ubah(Kerjaan kerjaan) async {
    _errorMessage = null;
    try {
      final updated = await _repo.update(kerjaan);
      _items = _sortedByDeadline(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui kerjaan. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleSelesai(Kerjaan kerjaan) async {
    _errorMessage = null;
    final targetSelesai = !kerjaan.selesai;
    try {
      final updated = await _repo.setSelesai(kerjaan.id, targetSelesai);
      _items = _sortedByDeadline(
        _items.map((item) => item.id == updated.id ? updated : item).toList(),
      );
      _isOffline = false;
      await _saveCache();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal mengubah status kerjaan. Butuh koneksi internet.';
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
      _errorMessage = 'Gagal menghapus kerjaan. Butuh koneksi internet.';
      notifyListeners();
      return false;
    }
  }

  static List<Kerjaan> _sortedByDeadline(List<Kerjaan> list) {
    final copy = List<Kerjaan>.from(list);
    copy.sort((a, b) => a.deadline.compareTo(b.deadline));
    return copy;
  }
}
