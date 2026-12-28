import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/utils/indonesian_date.dart';

void main() {
  test('menampilkan singkatan bulan Indonesia', () {
    expect(formatIndonesianDate(DateTime(2026, 1, 5)), '05 Jan 2026');
    expect(formatIndonesianDate(DateTime(2026, 5, 1)), '01 Mei 2026');
    expect(formatIndonesianDate(DateTime(2026, 8, 17)), '17 Agu 2026');
    expect(formatIndonesianDate(DateTime(2026, 10, 5)), '05 Okt 2026');
    expect(formatIndonesianDate(DateTime(2026, 12, 25)), '25 Des 2026');
  });

  test('mendukung pola tanggal dan waktu', () {
    expect(
      formatIndonesianDate(
        DateTime(2026, 5, 1, 9, 5),
        pattern: 'dd MMM yyyy, HH:mm',
      ),
      '01 Mei 2026, 09:05',
    );
    expect(
      formatIndonesianDate(
        DateTime(2026, 8, 17, 9, 5, 7),
        pattern: 'dd MMM yyyy, HH:mm:ss',
      ),
      '17 Agu 2026, 09:05:07',
    );
  });
}
