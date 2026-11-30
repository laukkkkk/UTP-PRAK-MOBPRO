import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Warna status deadline.
const Color deadlineRedColor = Color(0xFFEF4444);
const Color deadlineYellowColor = Color(0xFFF59E0B);
const Color deadlineGreenColor = Color(0xFF10B981);

/// Menghitung selisih hari kalender antara tanggal [deadline] dan hari ini (waktu lokal).
/// Bernilai negatif jika deadline sudah lewat.
int daysLeft(DateTime deadline, {DateTime? now}) {
  final localDeadline = deadline.toLocal();
  final localNow = (now ?? DateTime.now()).toLocal();

  final deadlineDate = DateTime.utc(
    localDeadline.year,
    localDeadline.month,
    localDeadline.day,
  );
  final todayDate = DateTime.utc(
    localNow.year,
    localNow.month,
    localNow.day,
  );

  return deadlineDate.difference(todayDate).inDays;
}

/// Menentukan warna indikator deadline berdasarkan sisa hari:
/// - `< 2` hari (termasuk terlambat): merah
/// - `< 4` hari: kuning
/// - `< 7` hari: hijau
/// - lainnya: `null` (warna default)
Color? deadlineColor(int daysLeft) {
  if (daysLeft < 2) return deadlineRedColor;
  if (daysLeft < 4) return deadlineYellowColor;
  if (daysLeft < 7) return deadlineGreenColor;
  return null;
}

/// Menghasilkan label teks sisa waktu deadline dalam bahasa Indonesia.
String deadlineLabel(int daysLeft) {
  if (daysLeft < 0) {
    return 'Terlambat ${daysLeft.abs()} hari';
  }
  if (daysLeft == 0) {
    return 'Hari ini';
  }
  if (daysLeft == 1) {
    return 'Besok';
  }
  return 'Sisa $daysLeft hari';
}

/// Memformat tanggal deadline menjadi format lokal Indonesia, contoh:
/// `Sen, 1 Des 2026, 23:59`.
String formatDeadline(DateTime deadline) {
  return DateFormat('EEE, d MMM yyyy, HH:mm', 'id_ID').format(
    deadline.toLocal(),
  );
}

/// Gaya warna kartu status untuk Tugas (merah) dan Kerjaan (kuning).
class StatusCardStyle {
  const StatusCardStyle({
    required this.backgroundColor,
    required this.borderColor,
    required this.textDecoration,
  });

  final Color backgroundColor;
  final Color borderColor;
  final TextDecoration textDecoration;
}

/// Mengembalikan warna kartu yang kontras di mode terang maupun gelap:
/// - Tugas belum selesai: tint merah lembut
/// - Kerjaan belum selesai: tint kuning lembut
/// - Selesai: netral dengan teks dicoret
StatusCardStyle statusCardStyle(
  BuildContext context, {
  required bool isTugas,
  required bool selesai,
}) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  if (selesai) {
    return StatusCardStyle(
      backgroundColor: colorScheme.surface,
      borderColor: colorScheme.outline,
      textDecoration: TextDecoration.lineThrough,
    );
  }

  final isDark = theme.brightness == Brightness.dark;
  if (isTugas) {
    return StatusCardStyle(
      backgroundColor:
          isDark ? const Color(0xFF451A1A) : const Color(0xFFFEF2F2),
      borderColor: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA),
      textDecoration: TextDecoration.none,
    );
  }

  return StatusCardStyle(
    backgroundColor:
        isDark ? const Color(0xFF422006) : const Color(0xFFFFFBEB),
    borderColor: isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A),
    textDecoration: TextDecoration.none,
  );
}
