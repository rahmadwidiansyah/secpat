import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:secpat_mobile/features/shell/presentation/widgets/sync_banner.dart';
import 'package:secpat_mobile/features/sync/presentation/bloc/sync_bloc.dart';

class _MockSyncBloc extends Mock implements SyncBloc {}

Widget _wrap(SyncBloc bloc) => BlocProvider<SyncBloc>.value(
      value: bloc,
      child: const MaterialApp(home: Scaffold(body: SyncBanner())),
    );

void main() {
  testWidgets('shows a retry banner when sync needs attention', (tester) async {
    final bloc = _MockSyncBloc();
    whenListen(
      bloc,
      Stream<SyncState>.value(const SyncState(
        status: SyncStatus.error,
        message: 'Jaringan lambat',
        pendingCount: 2,
      )),
      initialState: const SyncState(
        status: SyncStatus.error,
        message: 'Jaringan lambat',
        pendingCount: 2,
      ),
    );

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump();

    expect(find.textContaining('2 data belum terkirim'), findsOneWidget);
    expect(find.textContaining('Jaringan lambat'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    verify(() => bloc.add(const SyncRequested(force: true))).called(1);
  });

  testWidgets('hides the banner when everything is synced', (tester) async {
    final bloc = _MockSyncBloc();
    whenListen(
      bloc,
      Stream<SyncState>.value(const SyncState(status: SyncStatus.success)),
      initialState: const SyncState(status: SyncStatus.success),
    );

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump();

    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('menampilkan antrean push dan kegagalan pull sekaligus',
      (tester) async {
    final bloc = _MockSyncBloc();
    const state = SyncState(
      status: SyncStatus.error,
      pendingCount: 2,
      pullFailed: true,
      pullError: 'Server lambat',
    );
    whenListen(bloc, Stream<SyncState>.value(state), initialState: state);

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump();

    expect(find.textContaining('2 data belum terkirim'), findsOneWidget);
    expect(find.textContaining('Pembaruan server tertunda'), findsOneWidget);
    expect(find.textContaining('Server lambat'), findsOneWidget);
  });

  testWidgets('pull gagal tanpa antrean push menampilkan data server tertunda',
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

    expect(find.textContaining('Data server tertunda'), findsOneWidget);
    expect(find.textContaining('Koneksi lambat'), findsOneWidget);
  });
}
