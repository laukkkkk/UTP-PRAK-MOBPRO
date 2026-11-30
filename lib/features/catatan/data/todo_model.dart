/// Model data untuk tabel `todos`.
class Todo {
  const Todo({
    required this.id,
    required this.isi,
    required this.selesai,
    required this.createdAt,
  });

  final String id;
  final String isi;
  final bool selesai;
  final DateTime createdAt;

  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      id: json['id'] as String,
      isi: json['isi'] as String,
      selesai: json['selesai'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'isi': isi,
      'selesai': selesai,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toPayload() {
    return {
      'isi': isi,
      'selesai': selesai,
    };
  }

  Todo copyWith({
    String? id,
    String? isi,
    bool? selesai,
    DateTime? createdAt,
  }) {
    return Todo(
      id: id ?? this.id,
      isi: isi ?? this.isi,
      selesai: selesai ?? this.selesai,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
