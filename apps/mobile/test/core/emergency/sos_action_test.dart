import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/core/emergency/sos_action.dart';
import 'package:secpat_mobile/features/incident/data/repositories/sos_repository.dart';
import 'package:secpat_mobile/features/incident/presentation/sos_cooldown.dart';

class _FakeSosRepository implements SosRepository {
  _FakeSosRepository(this._handler);

  final Future<int?> Function() _handler;

  @override
  Future<int?> send({String? note}) => _handler();
}

Widget _app(Future<int?> Function() handler) {
  return RepositoryProvider<SosRepository>.value(
    value: _FakeSosRepository(handler),
    child: MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showSosAction(context),
            child: const Text('OPEN'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openAndSend(WidgetTester tester) async {
  await tester.tap(find.text('OPEN'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Kirim SOS'));
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  setUp(SosCooldown.resetForTest);

  testWidgets('0 recipient shows no-recipient dialog and does not start cooldown',
      (tester) async {
    await tester.pumpWidget(_app(() async => 0));

    await _openAndSend(tester);

    expect(find.text('Tidak ada petugas yang menerima SOS'), findsOneWidget);
    expect(find.text('Telepon darurat'), findsOneWidget);
    expect(SosCooldown.remaining, Duration.zero);
    expect(find.text('SOS dikirim ke 0 petugas.'), findsNothing);
  });

  testWidgets('recipient count shows sent message and starts cooldown',
      (tester) async {
    await tester.pumpWidget(_app(() async => 3));

    await _openAndSend(tester);

    expect(find.text('SOS dikirim ke 3 petugas.'), findsOneWidget);
    expect(SosCooldown.remaining, greaterThan(Duration.zero));
    expect(find.text('Tidak ada petugas yang menerima SOS'), findsNothing);
  });

  testWidgets('null recipient count uses legacy message and starts cooldown',
      (tester) async {
    await tester.pumpWidget(_app(() async => null));

    await _openAndSend(tester);

    expect(find.text('SOS terkirim ke petugas yang siaga.'), findsOneWidget);
    expect(SosCooldown.remaining, greaterThan(Duration.zero));
  });

  testWidgets('send failure keeps dialog open with emergency call button',
      (tester) async {
    await tester.pumpWidget(_app(() async => throw Exception('network')));

    await _openAndSend(tester);

    expect(
      find.text('SOS gagal dikirim. Periksa koneksi lalu coba lagi.'),
      findsOneWidget,
    );
    expect(find.text('Telepon darurat'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Kirim SOS'), findsOneWidget);
    expect(SosCooldown.remaining, Duration.zero);
  });
}
