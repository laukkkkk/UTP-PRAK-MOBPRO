/// Tipe pengerjaan tugas kuliah.
enum TipeTugas {
  individu('individu', 'Individu'),
  kelompok('kelompok', 'Kelompok');

  const TipeTugas(this.value, this.label);

  final String value;
  final String label;

  static TipeTugas fromString(String value) {
    return switch (value) {
      'kelompok' => TipeTugas.kelompok,
      _ => TipeTugas.individu,
    };
  }
}

/// Model data untuk tabel `tugas`.
class Tugas {
  const Tugas({
    required this.id,
    required this.judul,
    required this.matkul,
    required this.tipe,
    this.link,
    required this.deadline,
    required this.selesai,
    this.createdAt,
  });

  final String id;
  final String judul;
  final String matkul;
  final TipeTugas tipe;
  final String? link;
  final DateTime deadline;
  final bool selesai;
  final DateTime? createdAt;

  factory Tugas.fromJson(Map<String, dynamic> json) {
    return Tugas(
      id: json['id'] as String,
      judul: json['judul'] as String,
      matkul: json['matkul'] as String,
      tipe: TipeTugas.fromString(json['tipe'] as String? ?? 'individu'),
      link: json['link'] as String?,
      deadline: DateTime.parse(json['deadline'] as String).toLocal(),
      selesai: json['selesai'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'judul': judul,
      'matkul': matkul,
      'tipe': tipe.value,
      'link': link,
      'deadline': deadline.toUtc().toIso8601String(),
      'selesai': selesai,
      if (createdAt != null)
        'created_at': createdAt!.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toPayload() {
    return {
      'judul': judul,
      'matkul': matkul,
      'tipe': tipe.value,
      'link': link,
      'deadline': deadline.toUtc().toIso8601String(),
      'selesai': selesai,
    };
  }

  Tugas copyWith({
    String? id,
    String? judul,
    String? matkul,
    TipeTugas? tipe,
    String? link,
    bool clearLink = false,
    DateTime? deadline,
    bool? selesai,
    DateTime? createdAt,
  }) {
    return Tugas(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      matkul: matkul ?? this.matkul,
      tipe: tipe ?? this.tipe,
      link: clearLink ? null : (link ?? this.link),
      deadline: deadline ?? this.deadline,
      selesai: selesai ?? this.selesai,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
