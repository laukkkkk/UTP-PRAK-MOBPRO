import 'package:material_ui/material_ui.dart';

import '../data/tugas_model.dart';
import '../data/tugas_repository.dart';

/// Provider state untuk mengelola daftar tugas kuliah.
class TugasProvider extends ChangeNotifier {
  TugasProvider([this._repository]);

  TugasRepository? _repository;
  TugasRepository get _repo => _repository ??= TugasRepository();

  List<Tugas> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Tugas> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<Tugas> get belumSelesai =>
      _items.where((item) => !item.selesai).toList(growable: false);

  List<Tugas> get selesai =>
      _items.where((item) => item.selesai).toList(growable: false);

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repo.fetchAll();
      _items = _sortedByDeadline(fetched);
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar tugas. Periksa koneksi Anda.';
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
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menambahkan tugas. Coba lagi.';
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
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui tugas. Coba lagi.';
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
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal mengubah status tugas. Coba lagi.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> hapus(String id) async {
    _errorMessage = null;
    try {
      await _repo.delete(id);
      _items = _items.where((item) => item.id != id).toList();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Gagal menghapus tugas. Coba lagi.';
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
