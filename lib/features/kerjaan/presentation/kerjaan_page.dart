import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/deadline_utils.dart';
import '../data/kerjaan_model.dart';
import '../providers/kerjaan_provider.dart';
import 'kerjaan_form_sheet.dart';

/// Halaman tab Kerjaan untuk mengelola daftar pekerjaan freelance.
class KerjaanPage extends StatefulWidget {
  const KerjaanPage({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<KerjaanPage> createState() => _KerjaanPageState();
}

class _KerjaanPageState extends State<KerjaanPage> {
  bool _showSelesai = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<KerjaanProvider>().load();
      });
    }
  }

  void _openForm([Kerjaan? kerjaan]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => KerjaanFormSheet(initialKerjaan: kerjaan),
    );
  }

  Future<void> _confirmDelete(Kerjaan kerjaan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kerjaan?'),
        content: Text('Yakin ingin menghapus "${kerjaan.judul}"?'),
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
    final provider = context.read<KerjaanProvider>();
    final ok = await provider.hapus(kerjaan.id);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menghapus kerjaan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KerjaanProvider>();
    final visibleItems =
        _showSelesai ? provider.selesai : provider.belumSelesai;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kerjaan'),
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

  Widget _buildBody(KerjaanProvider provider, List<Kerjaan> visibleItems) {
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
                  Icons.work_outline,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  _showSelesai
                      ? 'Belum ada kerjaan yang selesai'
                      : 'Belum ada kerjaan',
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
                final kerjaan = visibleItems[index];
                return _KerjaanCard(
                  kerjaan: kerjaan,
                  onTap: () => _openForm(kerjaan),
                  onToggle: () => provider.toggleSelesai(kerjaan),
                  onDelete: () => _confirmDelete(kerjaan),
                );
              },
            ),
    );
  }
}

class _KerjaanCard extends StatelessWidget {
  const _KerjaanCard({
    required this.kerjaan,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  final Kerjaan kerjaan;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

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
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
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
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: style.textDecoration,
                      ),
                    ),
                    if (deskripsi != null && deskripsi.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        deskripsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          decoration: style.textDecoration,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formatDeadline(kerjaan.deadline),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (!kerjaan.selesai)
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
