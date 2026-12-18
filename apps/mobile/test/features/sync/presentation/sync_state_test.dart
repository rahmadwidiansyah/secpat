import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

void main() {
  test('offline with rejected item keeps needsReview visible', () {
    const state = SyncState(
      connection: SyncConnection.disconnected,
      dataState: SyncDataState.needsReview,
    );

    expect(state.connectionLabel, 'Tidak ada koneksi');
    expect(state.dataLabel, 'Perlu tindak lanjut');
  });

  test('connected and synced are separate labels', () {
    const state = SyncState(
      connection: SyncConnection.connected,
      dataState: SyncDataState.synced,
    );

    expect(state.connectionLabel, 'Tersambung');
    expect(state.dataLabel, 'Tersinkron');
  });
}
