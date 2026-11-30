import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/deadline_utils.dart';
import '../data/tugas_model.dart';
import '../providers/tugas_provider.dart';
import 'tugas_form_sheet.dart';

/// Halaman tab Tugas untuk mengelola daftar tugas kuliah.
class TugasPage extends StatefulWidget {
  const TugasPage({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<TugasPage> createState() => _TugasPageState();
}

class _TugasPageState extends State<TugasPage> {
  bool _showSelesai = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<TugasProvider>().load();
      });
    }
  }

  void _openForm([Tugas? tugas]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TugasFormSheet(initialTugas: tugas),
    );
  }

  Future<void> _confirmDelete(Tugas tugas) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('Yakin ingin menghapus "${tugas.judul}"?'),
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
    final provider = context.read<TugasProvider>();
    final ok = await provider.hapus(tugas.id);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Gagal menghapus tugas.')),
      );
    }
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TugasProvider>();
    final visibleItems =
        _showSelesai ? provider.selesai : provider.belumSelesai;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tugas'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Belum selesai'),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Selesai'),
                  ),
                ],
                selected: {_showSelesai},
                onSelectionChanged: (selection) {
                  setState(() => _showSelesai = selection.first);
                },
              ),
            ),
          ),
          Expanded(
            child: _buildBody(provider, visibleItems),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(TugasProvider provider, List<Tugas> visibleItems) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => provider.load(),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.load(),
      child: visibleItems.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                Icon(
                  Icons.assignment_turned_in_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  _showSelesai
                      ? 'Belum ada tugas yang selesai'
                      : 'Belum ada tugas',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: visibleItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final tugas = visibleItems[index];
                return _TugasCard(
                  tugas: tugas,
                  onTap: () => _openForm(tugas),
                  onToggle: () => provider.toggleSelesai(tugas),
                  onDelete: () => _confirmDelete(tugas),
                  onOpenLink: tugas.link != null && tugas.link!.trim().isNotEmpty
                      ? () => _openLink(tugas.link!)
                      : null,
                );
              },
            ),
    );
  }
}

class _TugasCard extends StatelessWidget {
  const _TugasCard({
    required this.tugas,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
    this.onOpenLink,
  });

  final Tugas tugas;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onOpenLink;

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
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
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
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: style.textDecoration,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tugas.matkul,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        decoration: style.textDecoration,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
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
                        if (!tugas.selesai)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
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
                    if (onOpenLink != null) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: onOpenLink,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('Buka link'),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    onTap();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
