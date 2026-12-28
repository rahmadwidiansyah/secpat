/// Jeda antar-SOS dari HP ini. Panggil markSent() hanya setelah kirim berhasil.
class SosCooldown {
  SosCooldown._();
  static const wait = Duration(seconds: 60);
  static DateTime? _last;

  static Duration get remaining {
    final last = _last;
    if (last == null) return Duration.zero;
    final left = wait - DateTime.now().difference(last);
    return left.isNegative ? Duration.zero : left;
  }

  static void markSent() => _last = DateTime.now();

  static void resetForTest() => _last = null;
}
