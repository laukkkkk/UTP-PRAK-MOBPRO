import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:ingatin/core/utils/deadline_utils.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('daysLeft', () {
    final baseNow = DateTime(2026, 12, 1, 23, 50);

    test('menghitung selisih hari kalender walaupun beda jam', () {
      expect(daysLeft(DateTime(2026, 12, 2, 0, 5), now: baseNow), 1);
      expect(daysLeft(DateTime(2026, 12, 1, 8, 0), now: baseNow), 0);
      expect(daysLeft(DateTime(2026, 11, 29, 23, 59), now: baseNow), -2);
    });

    test('menghitung batas 1, 2, 3, 4, 6, 7 hari dengan benar', () {
      expect(daysLeft(DateTime(2026, 12, 2, 12, 0), now: baseNow), 1);
      expect(daysLeft(DateTime(2026, 12, 3, 12, 0), now: baseNow), 2);
      expect(daysLeft(DateTime(2026, 12, 4, 12, 0), now: baseNow), 3);
      expect(daysLeft(DateTime(2026, 12, 5, 12, 0), now: baseNow), 4);
      expect(daysLeft(DateTime(2026, 12, 7, 12, 0), now: baseNow), 6);
      expect(daysLeft(DateTime(2026, 12, 8, 12, 0), now: baseNow), 7);
    });
  });

  group('deadlineColor', () {
    test('batas < 2 hari (terlambat, 0, 1) berwarna merah', () {
      expect(deadlineColor(-2), deadlineRedColor);
      expect(deadlineColor(0), deadlineRedColor);
      expect(deadlineColor(1), deadlineRedColor);
    });

    test('batas 2 dan 3 hari berwarna kuning', () {
      expect(deadlineColor(2), deadlineYellowColor);
      expect(deadlineColor(3), deadlineYellowColor);
    });

    test('batas 4 dan 6 hari berwarna hijau', () {
      expect(deadlineColor(4), deadlineGreenColor);
      expect(deadlineColor(6), deadlineGreenColor);
    });

    test('batas >= 7 hari mengembalikan null', () {
      expect(deadlineColor(7), isNull);
      expect(deadlineColor(14), isNull);
    });
  });

  group('deadlineLabel & formatDeadline', () {
    test('menghasilkan label bahasa Indonesia yang sesuai', () {
      expect(deadlineLabel(-2), 'Terlambat 2 hari');
      expect(deadlineLabel(0), 'Hari ini');
      expect(deadlineLabel(1), 'Besok');
      expect(deadlineLabel(5), 'Sisa 5 hari');
    });

    test('memformat tanggal deadline dengan locale id_ID', () {
      final formatted = formatDeadline(DateTime(2026, 12, 1, 23, 59));
      expect(formatted, contains('1'));
      expect(formatted, contains('2026'));
      expect(formatted, contains('23:59'));
    });
  });
}
