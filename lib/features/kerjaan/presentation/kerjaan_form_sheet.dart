import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/deadline_utils.dart';
import '../data/kerjaan_model.dart';
import '../providers/kerjaan_provider.dart';

/// Bottom sheet form untuk menambah atau mengubah Kerjaan.
class KerjaanFormSheet extends StatefulWidget {
  const KerjaanFormSheet({super.key, this.initialKerjaan});

  final Kerjaan? initialKerjaan;

  @override
  State<KerjaanFormSheet> createState() => _KerjaanFormSheetState();
}

class _KerjaanFormSheetState extends State<KerjaanFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _deskripsiController;
  late DateTime _deadline;
  bool _isSaving = false;

  bool get _isEditing => widget.initialKerjaan != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialKerjaan;
    _judulController = TextEditingController(text: initial?.judul ?? '');
    _deskripsiController =
        TextEditingController(text: initial?.deskripsi ?? '');
    final now = DateTime.now();
    _deadline = initial?.deadline ??
        DateTime(now.year, now.month, now.day + 1, 23, 59);
  }

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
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

    final rawDeskripsi = _deskripsiController.text.trim();
    final deskripsi = rawDeskripsi.isEmpty ? null : rawDeskripsi;
    final provider = context.read<KerjaanProvider>();

    final bool success;
    if (_isEditing) {
      final updated = widget.initialKerjaan!.copyWith(
        judul: _judulController.text.trim(),
        deskripsi: deskripsi,
        clearDeskripsi: deskripsi == null,
        deadline: _deadline,
      );
      success = await provider.ubah(updated);
    } else {
      final created = Kerjaan(
        id: '',
        judul: _judulController.text.trim(),
        deskripsi: deskripsi,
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
            provider.errorMessage ?? 'Gagal menyimpan kerjaan.',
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
                _isEditing ? 'Ubah Kerjaan' : 'Tambah Kerjaan',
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
                  labelText: 'Judul kerjaan',
                  hintText: 'Contoh: Desain Landing Page Klien',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul kerjaan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskripsiController,
                enabled: !_isSaving,
                minLines: 2,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  hintText: 'Catatan atau rincian pekerjaan',
                  alignLabelWithHint: true,
                ),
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
