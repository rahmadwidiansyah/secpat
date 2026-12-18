import 'dart:async';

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
    final db = AppDatabase.forTesting();
    addTearDown(db.close);
    await db.outboxDao.insertOutbox(
      OutboxCompanion.insert(
        id: 'ob-1',
        eventType: 'incident.created',
        payloadJson: '{}',
        idempotencyKey: 'idem-1',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    await db.outboxDao.markOutboxRejected('ob-1', 'Hanya penerima');

    final bloc = _MockSyncBloc();
    whenListen(
      bloc,
      Stream<SyncState>.value(
        const SyncState(
          connection: SyncConnection.disconnected,
          dataState: SyncDataState.needsReview,
          pendingCount: 2,
          rejectedCount: 1,
        ),
      ),
      initialState: const SyncState(),
    );

    await tester.pumpWidget(
      BlocProvider<SyncBloc>.value(
        value: bloc,
        child: MaterialApp(
          home: SyncCenterScreen(
            loadRejected: () => db.outboxDao.getRejectedOutbox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada koneksi'), findsOneWidget);
    expect(find.text('Perlu tindak lanjut'), findsOneWidget);
    expect(find.text('2 data menunggu'), findsOneWidget);
    expect(find.text('incident.created'), findsOneWidget);
    expect(find.textContaining('Percobaan 1'), findsOneWidget);
    expect(find.textContaining('Hanya penerima'), findsOneWidget);
    expect(find.text('Muat ulang'), findsOneWidget);
  });

  testWidgets('badge ringkasan tidak berubah lebar saat teks status berubah',
      (tester) async {
    final states = StreamController<SyncState>();
    addTearDown(states.close);
    final bloc = _MockSyncBloc();
    whenListen(
      bloc,
      states.stream,
      initialState: const SyncState(
        connection: SyncConnection.connected,
        dataState: SyncDataState.syncing,
        pendingCount: 0,
      ),
    );

    await tester.pumpWidget(
      BlocProvider<SyncBloc>.value(
        value: bloc,
        child: MaterialApp(
          home: SyncCenterScreen(loadRejected: () async => const []),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dataChip = find.byKey(const ValueKey('sync-data-chip'));
    final pendingChip = find.byKey(const ValueKey('sync-pending-chip'));
    final firstData = tester.getSize(dataChip);
    final firstPending = tester.getSize(pendingChip);
    expect(tester.getTopLeft(dataChip).dy, tester.getTopLeft(pendingChip).dy);

    states.add(const SyncState(
      connection: SyncConnection.connected,
      dataState: SyncDataState.synced,
      pendingCount: 12345,
    ));
    await tester.pumpAndSettle();

    expect(tester.getSize(dataChip).width, firstData.width);
    expect(tester.getSize(pendingChip).width, firstPending.width);
    expect(tester.getTopLeft(dataChip).dy, tester.getTopLeft(pendingChip).dy);
  });
}
