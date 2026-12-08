abstract class MasterSyncRepository {
  /// Menarik master data (checkpoint, route, shift, jadwal, assignment,
  /// QR key, prioritas) lalu menyimpannya ke database lokal.
  Future<void> syncMasterData();
}
