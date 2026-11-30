import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/deadline_utils.dart';
import '../data/tugas_model.dart';
import '../providers/tugas_provider.dart';

/// Bottom sheet form untuk menambah atau mengubah Tugas.
class TugasFormSheet extends StatefulWidget {
  const TugasFormSheet({super.key, this.initialTugas});

  final Tugas? initialTugas;

  @override
  State<TugasFormSheet> createState() => _TugasFormSheetState();
}

class _TugasFormSheetState extends State<TugasFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _matkulController;
  late final TextEditingController _linkController;
  late TipeTugas _tipe;
  late DateTime _deadline;
  bool _isSaving = false;

  bool get _isEditing => widget.initialTugas != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTugas;
    _judulController = TextEditingController(text: initial?.judul ?? '');
    _matkulController = TextEditingController(text: initial?.matkul ?? '');
    _linkController = TextEditingController(text: initial?.link ?? '');
    _tipe = initial?.tipe ?? TipeTugas.individu;
    final now = DateTime.now();
    _deadline = initial?.deadline ??
        DateTime(now.year, now.month, now.day + 1, 23, 59);
  }

  @override
  void dispose() {
    _judulController.dispose();
    _matkulController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _deadline = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _deadline.hour,
        _deadline.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
    );
    if (picked == null) return;
    setState(() {
      _deadline = DateTime(
        _deadline.year,
        _deadline.month,
        _deadline.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _isSaving = true);

    final rawLink = _linkController.text.trim();
    final link = rawLink.isEmpty ? null : rawLink;
    final provider = context.read<TugasProvider>();

    final bool success;
    if (_isEditing) {
      final updated = widget.initialTugas!.copyWith(
        judul: _judulController.text.trim(),
        matkul: _matkulController.text.trim(),
        tipe: _tipe,
        link: link,
        clearLink: link == null,
        deadline: _deadline,
      );
      success = await provider.ubah(updated);
    } else {
      final created = Tugas(
        id: '',
        judul: _judulController.text.trim(),
        matkul: _matkulController.text.trim(),
        tipe: _tipe,
        link: link,
        deadline: _deadline,
        selesai: false,
      );
      success = await provider.tambah(created);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal menyimpan tugas.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Ubah Tugas' : 'Tambah Tugas',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _judulController,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Judul tugas',
                  hintText: 'Contoh: Laporan Modul 3',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul tugas wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _matkulController,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Mata kuliah',
                  hintText: 'Contoh: Mobile Programming',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Mata kuliah wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Tipe tugas',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              SegmentedButton<TipeTugas>(
                segments: const [
                  ButtonSegment(
                    value: TipeTugas.individu,
                    label: Text('Individu'),
                    icon: Icon(Icons.person_outline),
                  ),
                  ButtonSegment(
                    value: TipeTugas.kelompok,
                    label: Text('Kelompok'),
                    icon: Icon(Icons.group_outlined),
                  ),
                ],
                selected: {_tipe},
                onSelectionChanged: _isSaving
                    ? null
                    : (selection) {
                        setState(() => _tipe = selection.first);
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _linkController,
                enabled: !_isSaving,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Link pengumpulan (opsional)',
                  hintText: 'https://...',
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return null;
                  final uri = Uri.tryParse(text);
                  if (uri == null ||
                      (uri.scheme != 'http' && uri.scheme != 'https') ||
                      uri.host.isEmpty) {
                    return 'Link harus diawali http:// atau https://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Deadline',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSaving ? null : _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(
                        '${_deadline.day}/${_deadline.month}/${_deadline.year}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSaving ? null : _pickTime,
                      icon: const Icon(Icons.access_time_outlined, size: 18),
                      label: Text(
                        '${_deadline.hour.toString().padLeft(2, '0')}:'
                        '${_deadline.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                formatDeadline(_deadline),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Simpan Perubahan' : 'Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
