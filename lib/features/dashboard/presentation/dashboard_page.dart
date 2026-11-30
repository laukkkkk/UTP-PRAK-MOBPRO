import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/deadline_utils.dart';
import '../../../core/widgets/state_views.dart';
import '../../catatan/data/note_model.dart';
import '../../catatan/data/todo_model.dart';
import '../../catatan/providers/notes_provider.dart';
import '../../catatan/providers/todos_provider.dart';
import '../../kerjaan/data/kerjaan_model.dart';
import '../../kerjaan/providers/kerjaan_provider.dart';
import '../../tugas/data/tugas_model.dart';
import '../../tugas/providers/tugas_provider.dart';

/// Halaman tab Dashboard yang menampilkan ringkasan seluruh fitur Ingatin.
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.onSelectTab,
  });

  final ValueChanged<int> onSelectTab;

  Future<void> _refreshAll(BuildContext context) async {
    final tugas = context.read<TugasProvider>();
    final kerjaan = context.read<KerjaanProvider>();
    final todos = context.read<TodosProvider>();
    final notes = context.read<NotesProvider>();

    await Future.wait([
      tugas.load(),
      kerjaan.load(),
      todos.load(),
      notes.load(),
    ]);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tugasProvider = context.watch<TugasProvider>();
    final kerjaanProvider = context.watch<KerjaanProvider>();
    final todosProvider = context.watch<TodosProvider>();
    final notesProvider = context.watch<NotesProvider>();

    final tugasAktif = tugasProvider.belumSelesai;
    final tugasTerdekat = tugasAktif.take(15).toList(growable: false);
    final kerjaanAktif = kerjaanProvider.belumSelesai;
    final todosAktif = todosProvider.items
        .where((todo) => !todo.selesai)
        .toList(growable: false);
    final catatanTerbaru = notesProvider.items.take(5).toList(growable: false);

    final todayLabel = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(DateTime.now());
    final isOffline = tugasProvider.isOffline ||
        kerjaanProvider.isOffline ||
        todosProvider.isOffline ||
        notesProvider.isOffline;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (isOffline) ...[
              const OfflineBanner(),
              const SizedBox(height: 4),
            ],
            Text(
              '${_greeting()}!',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              todayLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.75,
              children: [
                _SummaryStatCard(
                  label: 'Tugas Aktif',
                  count: tugasAktif.length,
                  icon: Icons.assignment_outlined,
                  onTap: () => onSelectTab(1),
                ),
                _SummaryStatCard(
                  label: 'Kerjaan Aktif',
                  count: kerjaanAktif.length,
                  icon: Icons.work_outline,
                  onTap: () => onSelectTab(2),
                ),
                _SummaryStatCard(
                  label: 'To-do Aktif',
                  count: todosAktif.length,
                  icon: Icons.checklist_outlined,
                  onTap: () => onSelectTab(3),
                ),
                _SummaryStatCard(
                  label: 'Catatan',
                  count: notesProvider.items.length,
                  icon: Icons.note_alt_outlined,
                  onTap: () => onSelectTab(3),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionHeader(
              title: 'Tugas Terdekat',
              onSeeAll: () => onSelectTab(1),
            ),
            const SizedBox(height: 8),
            if (tugasTerdekat.isEmpty)
              const _EmptySectionText('Tidak ada tugas aktif.')
            else
              ...tugasTerdekat.map(
                (tugas) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DashboardTugasCard(
                    tugas: tugas,
                    onToggle: () => tugasProvider.toggleSelesai(tugas),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            _SectionHeader(
              title: 'Kerjaan Aktif',
              onSeeAll: () => onSelectTab(2),
            ),
            const SizedBox(height: 8),
            if (kerjaanAktif.isEmpty)
              const _EmptySectionText('Tidak ada kerjaan aktif.')
            else
              ...kerjaanAktif.map(
                (kerjaan) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DashboardKerjaanCard(
                    kerjaan: kerjaan,
                    onToggle: () => kerjaanProvider.toggleSelesai(kerjaan),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            _SectionHeader(
              title: 'To-do Aktif',
              onSeeAll: () => onSelectTab(3),
            ),
            const SizedBox(height: 8),
            if (todosAktif.isEmpty)
              const _EmptySectionText('Tidak ada to-do aktif.')
            else
              ...todosAktif.map(
                (todo) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DashboardTodoTile(
                    todo: todo,
                    onToggle: () => todosProvider.toggleSelesai(todo),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            _SectionHeader(
              title: 'Catatan Terbaru',
              onSeeAll: () => onSelectTab(3),
            ),
            const SizedBox(height: 8),
            if (catatanTerbaru.isEmpty)
              const _EmptySectionText('Belum ada catatan.')
            else
              ...catatanTerbaru.map(
                (note) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DashboardNoteCard(note: note),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  Text(
                    '$count',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.onSeeAll,
  });

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: const Text('Lihat semua'),
        ),
      ],
    );
  }
}

class _EmptySectionText extends StatelessWidget {
  const _EmptySectionText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.color
                    ?.withValues(alpha: 0.7),
              ),
        ),
      ),
    );
  }
}

class _DashboardTugasCard extends StatelessWidget {
  const _DashboardTugasCard({
    required this.tugas,
    required this.onToggle,
  });

  final Tugas tugas;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = statusCardStyle(
      context,
      isTugas: true,
      selesai: tugas.selesai,
    );
    final sisaHari = daysLeft(tugas.deadline);
    final badgeColor = deadlineColor(sisaHari);

    return Card(
      color: style.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: style.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: tugas.selesai,
              onChanged: (_) => onToggle(),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tugas.judul,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: style.textDecoration,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tugas.matkul,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tugas.tipe.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        formatDeadline(tugas.deadline),
                        style: theme.textTheme.bodySmall,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (badgeColor ?? theme.colorScheme.primary)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          deadlineLabel(sisaHari),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: badgeColor ?? theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardKerjaanCard extends StatelessWidget {
  const _DashboardKerjaanCard({
    required this.kerjaan,
    required this.onToggle,
  });

  final Kerjaan kerjaan;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = statusCardStyle(
      context,
      isTugas: false,
      selesai: kerjaan.selesai,
    );
    final sisaHari = daysLeft(kerjaan.deadline);
    final badgeColor = deadlineColor(sisaHari);
    final deskripsi = kerjaan.deskripsi?.trim();

    return Card(
      color: style.backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: style.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: kerjaan.selesai,
              onChanged: (_) => onToggle(),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kerjaan.judul,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: style.textDecoration,
                    ),
                  ),
                  if (deskripsi != null && deskripsi.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      deskripsi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        formatDeadline(kerjaan.deadline),
                        style: theme.textTheme.bodySmall,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (badgeColor ?? theme.colorScheme.primary)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          deadlineLabel(sisaHari),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: badgeColor ?? theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTodoTile extends StatelessWidget {
  const _DashboardTodoTile({
    required this.todo,
    required this.onToggle,
  });

  final Todo todo;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: CheckboxListTile(
        value: todo.selesai,
        onChanged: (_) => onToggle(),
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(todo.isi),
      ),
    );
  }
}

class _DashboardNoteCard extends StatelessWidget {
  const _DashboardNoteCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note.isi,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 6),
            Text(
              formatDeadline(note.createdAt),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
