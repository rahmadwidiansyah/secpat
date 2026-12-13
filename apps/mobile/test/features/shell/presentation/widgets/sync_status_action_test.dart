import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/sync_status_action.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _MockSyncBloc extends Mock implements SyncBloc {}

Widget _wrap(SyncBloc bloc) => BlocProvider<SyncBloc>.value(
      value: bloc,
      child: const MaterialApp(home: Scaffold(body: SyncStatusAction())),
    );

void main() {
  testWidgets('ikon cloud_upload untuk antrean push', (tester) async {
    final bloc = _MockSyncBloc();
    const state = SyncState(status: SyncStatus.idle, pendingCount: 1);
    whenListen(bloc, Stream<SyncState>.value(state), initialState: state);

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump();

    expect(find.byIcon(Icons.cloud_upload), findsOneWidget);
  });

  testWidgets('ikon cloud_off untuk pull gagal tanpa antrean push',
      (tester) async {
    final bloc = _MockSyncBloc();
    const state = SyncState(
      status: SyncStatus.error,
      pullFailed: true,
      pullError: 'Koneksi lambat',
    );
    whenListen(bloc, Stream<SyncState>.value(state), initialState: state);

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump();

    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
  });

  testWidgets('antrean push tetap terlihat saat pull gagal', (tester) async {
    final bloc = _MockSyncBloc();
    const state = SyncState(
      status: SyncStatus.error,
      pendingCount: 1,
      pullFailed: true,
      pullError: 'Koneksi lambat',
    );
    whenListen(bloc, Stream<SyncState>.value(state), initialState: state);

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump();

    expect(find.byIcon(Icons.cloud_upload), findsOneWidget);
  });
}
