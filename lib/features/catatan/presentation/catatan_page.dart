import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/deadline_utils.dart';
import '../../../core/widgets/state_views.dart';
import '../data/note_model.dart';
import '../data/todo_model.dart';
import '../providers/notes_provider.dart';
import '../providers/todos_provider.dart';

enum _CatatanTab { catatan, todo }

/// Halaman tab Catatan yang memuat bagian Catatan dan To-do.
class CatatanPage extends StatefulWidget {
  const CatatanPage({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<CatatanPage> createState() => _CatatanPageState();
}

class _CatatanPageState extends State<CatatanPage> {
  _CatatanTab _activeTab = _CatatanTab.catatan;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<NotesProvider>().load();
        context.read<TodosProvider>().load();
      });
    }
  }

  void _openNoteForm([Note? note]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _NoteFormSheet(initialNote: note),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan'),
      ),
      floatingActionButton: _activeTab == _CatatanTab.catatan
          ? FloatingActionButton.extended(
              onPressed: () => _openNoteForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_CatatanTab>(
                segments: const [
                  ButtonSegment(
                    value: _CatatanTab.catatan,
                    label: Text('Catatan'),
                    icon: Icon(Icons.note_alt_outlined),
                  ),
                  ButtonSegment(
                    value: _CatatanTab.todo,
                    label: Text('To-do'),
                    icon: Icon(Icons.checklist_outlined),
                  ),
                ],
                selected: {_activeTab},
                onSelectionChanged: (selection) {
                  setState(() => _activeTab = selection.first);
                },
              ),
            ),
          ),
          Expanded(
            child: _activeTab == _CatatanTab.catatan
                ? _NotesSection(onEdit: _openNoteForm)
                : const _TodosSection(),
          ),
        ],
      ),
    );
  }
}

class _NotesSection extends StatelessWidget {
  const _NotesSection({required this.onEdit});

  final ValueChanged<Note> onEdit;

  Future<void> _confirmDelete(BuildContext context, Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: const Text('Yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final provider = context.read<NotesProvider>();
    final ok = await provider.hapus(note.id);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menghapus catatan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotesProvider>();

    if (provider.isLoading && provider.items.isEmpty) {
      return const LoadingStateView();
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return ErrorStateView(
        message: provider.errorMessage!,
        onRetry: () => provider.load(),
      );
    }

    return Column(
      children: [
        if (provider.isOffline) const OfflineBanner(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => provider.load(),
            child: provider.items.isEmpty
                ? const EmptyStateView(
                    icon: Icons.note_alt_outlined,
                    message: 'Belum ada catatan',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: provider.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final note = provider.items[index];
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => onEdit(note),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        note.isi,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        formatDeadline(note.createdAt),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      onEdit(note);
                                    } else if (value == 'delete') {
                                      _confirmDelete(context, note);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Ubah'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Hapus'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _NoteFormSheet extends StatefulWidget {
  const _NoteFormSheet({this.initialNote});

  final Note? initialNote;

  @override
  State<_NoteFormSheet> createState() => _NoteFormSheetState();
}

class _NoteFormSheetState extends State<_NoteFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _isiController;
  bool _isSaving = false;

  bool get _isEditing => widget.initialNote != null;

  @override
  void initState() {
    super.initState();
    _isiController = TextEditingController(text: widget.initialNote?.isi ?? '');
  }

  @override
  void dispose() {
    _isiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _isSaving = true);
    final provider = context.read<NotesProvider>();

    final bool ok;
    if (_isEditing) {
      ok = await provider.ubah(widget.initialNote!, _isiController.text);
    } else {
      ok = await provider.tambah(_isiController.text);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menyimpan catatan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                _isEditing ? 'Ubah Catatan' : 'Tambah Catatan',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _isiController,
                enabled: !_isSaving,
                autofocus: true,
                minLines: 4,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Isi catatan',
                  hintText: 'Tulis catatan di sini...',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Isi catatan wajib diisi';
                  }
                  return null;
                },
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

class _TodosSection extends StatefulWidget {
  const _TodosSection();

  @override
  State<_TodosSection> createState() => _TodosSectionState();
}

class _TodosSectionState extends State<_TodosSection> {
  final _quickAddController = TextEditingController();
  bool _isAdding = false;

  @override
  void dispose() {
    _quickAddController.dispose();
    super.dispose();
  }

  Future<void> _quickAdd() async {
    final text = _quickAddController.text.trim();
    if (text.isEmpty || _isAdding) return;

    setState(() => _isAdding = true);
    final provider = context.read<TodosProvider>();
    final ok = await provider.tambah(text);
    if (!mounted) return;
    setState(() => _isAdding = false);

    if (ok) {
      _quickAddController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menambahkan to-do.'),
        ),
      );
    }
  }

  Future<void> _editTodo(Todo todo) async {
    final controller = TextEditingController(text: todo.isi);
    final newText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah To-do'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Isi to-do',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isEmpty) return;
              Navigator.of(dialogContext).pop(trimmed);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newText == null || !mounted) return;
    final provider = context.read<TodosProvider>();
    final ok = await provider.ubah(todo, newText);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal memperbarui to-do.'),
        ),
      );
    }
  }

  Future<void> _confirmDelete(Todo todo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus to-do?'),
        content: Text('Yakin ingin menghapus "${todo.isi}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final provider = context.read<TodosProvider>();
    final ok = await provider.hapus(todo.id);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menghapus to-do.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodosProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quickAddController,
                  enabled: !_isAdding,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _quickAdd(),
                  decoration: const InputDecoration(
                    hintText: 'Tambah to-do cepat...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isAdding ? null : _quickAdd,
                  child: _isAdding
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildList(provider)),
      ],
    );
  }

  Future<void> _toggleTodo(TodosProvider provider, Todo todo) async {
    final ok = await provider.toggleSelesai(todo);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal mengubah status to-do.',
          ),
        ),
      );
    }
  }

  Widget _buildList(TodosProvider provider) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const LoadingStateView();
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return ErrorStateView(
        message: provider.errorMessage!,
        onRetry: () => provider.load(),
      );
    }

    return Column(
      children: [
        if (provider.isOffline) const OfflineBanner(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => provider.load(),
            child: provider.items.isEmpty
                ? const EmptyStateView(
                    icon: Icons.checklist_outlined,
                    message: 'Belum ada to-do',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: provider.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final todo = provider.items[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _editTodo(todo),
                          leading: Checkbox(
                            value: todo.selesai,
                            onChanged: (_) => _toggleTodo(provider, todo),
                          ),
                          title: Text(
                            todo.isi,
                            style: TextStyle(
                              decoration: todo.selesai
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editTodo(todo);
                              } else if (value == 'delete') {
                                _confirmDelete(todo);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Hapus'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
