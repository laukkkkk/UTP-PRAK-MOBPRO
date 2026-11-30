/// Model data untuk tabel `kerjaan`.
class Kerjaan {
  const Kerjaan({
    required this.id,
    required this.judul,
    this.deskripsi,
    required this.deadline,
    required this.selesai,
    this.createdAt,
  });

  final String id;
  final String judul;
  final String? deskripsi;
  final DateTime deadline;
  final bool selesai;
  final DateTime? createdAt;

  factory Kerjaan.fromJson(Map<String, dynamic> json) {
    return Kerjaan(
      id: json['id'] as String,
      judul: json['judul'] as String,
      deskripsi: json['deskripsi'] as String?,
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
      'deskripsi': deskripsi,
      'deadline': deadline.toUtc().toIso8601String(),
      'selesai': selesai,
      if (createdAt != null)
        'created_at': createdAt!.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toPayload() {
    return {
      'judul': judul,
      'deskripsi': deskripsi,
      'deadline': deadline.toUtc().toIso8601String(),
      'selesai': selesai,
    };
  }

  Kerjaan copyWith({
    String? id,
    String? judul,
    String? deskripsi,
    bool clearDeskripsi = false,
    DateTime? deadline,
    bool? selesai,
    DateTime? createdAt,
  }) {
    return Kerjaan(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      deskripsi: clearDeskripsi ? null : (deskripsi ?? this.deskripsi),
      deadline: deadline ?? this.deadline,
      selesai: selesai ?? this.selesai,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
