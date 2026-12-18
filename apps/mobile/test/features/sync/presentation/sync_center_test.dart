import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/core/database/app_database.dart' hide SyncState;
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:secpat_mobile/features/sync/presentation/screens/sync_center_screen.dart';

class _MockSyncBloc extends Mock implements SyncBloc {}

void main() {
  testWidgets('menampilkan dua dimensi dan item ditolak yang persisten',
      (tester) async {
    final bloc = _MockSyncBloc();
    whenListen(
      bloc,
      Stream<SyncState>.value(
        const SyncState(
          connection: SyncConnection.disconnected,
          dataState: SyncDataState.needsReview,
          pendingCount: 2,
        ),
      ),
      initialState: const SyncState(),
    );

    await tester.pumpWidget(
      BlocProvider<SyncBloc>.value(
        value: bloc,
        child: MaterialApp(
          home: SyncCenterScreen(loadRejected: () async => <OutboxData>[]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Tidak ada koneksi'), findsOneWidget);
    expect(find.text('Perlu tindak lanjut'), findsOneWidget);
    expect(find.text('2 data menunggu'), findsOneWidget);
    expect(find.text('Belum ada item perlu tindak lanjut'), findsOneWidget);
  });
}
