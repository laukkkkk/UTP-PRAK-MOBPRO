/// Model data untuk tabel `notes`.
class Note {
  const Note({
    required this.id,
    required this.isi,
    required this.createdAt,
  });

  final String id;
  final String isi;
  final DateTime createdAt;

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as String,
      isi: json['isi'] as String,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'isi': isi,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toPayload() {
    return {
      'isi': isi,
    };
  }

  Note copyWith({
    String? id,
    String? isi,
    DateTime? createdAt,
  }) {
    return Note(
      id: id ?? this.id,
      isi: isi ?? this.isi,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
