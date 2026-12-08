import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/face_verification/domain/entities/face_verification_params.dart';
import 'package:secpat_mobile/features/face_verification/domain/repositories/face_verification_repository.dart';
import 'package:secpat_mobile/features/face_verification/domain/usecases/record_face_verification_usecase.dart';
import 'package:secpat_mobile/features/face_verification/presentation/screens/face_verification_screen.dart';

class _FakeFaceRepository implements FaceVerificationRepository {
  final List<FaceVerificationParams> recorded = [];

  @override
  Future<String> record(FaceVerificationParams params) async {
    recorded.add(params);
    return 'outbox-1';
  }
}

void main() {
  testWidgets('screen merender status no-model + tombol catat + enrollment nonaktif',
      (tester) async {
    final fakeRepository = _FakeFaceRepository();
    final useCase = RecordFaceVerificationUseCase(fakeRepository);

    await tester.pumpWidget(
      RepositoryProvider<RecordFaceVerificationUseCase>.value(
        value: useCase,
        child: const MaterialApp(home: FaceVerificationScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Model perangkat belum tersedia'), findsOneWidget);
    expect(find.text('Catat pemeriksaan wajah'), findsOneWidget);
    expect(find.text('Terkirim (antre)'), findsNothing);

    // Tombol enrollment tetap nonaktif tanpa model.
    final enrollment = tester.widget<FilledButton>(
      find.byWidgetPredicate(
        (w) => w is FilledButton && w.onPressed == null,
      ),
    );
    expect(enrollment, isNotNull);
  });

  testWidgets('tap "Catat pemeriksaan wajah" enqueue result=unavailable',
      (tester) async {
    final fakeRepository = _FakeFaceRepository();
    final useCase = RecordFaceVerificationUseCase(fakeRepository);

    await tester.pumpWidget(
      RepositoryProvider<RecordFaceVerificationUseCase>.value(
        value: useCase,
        child: const MaterialApp(home: FaceVerificationScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Catat pemeriksaan wajah'));
    await tester.pumpAndSettle();

    expect(fakeRepository.recorded, hasLength(1));
    expect(fakeRepository.recorded.single.result, 'unavailable');
    expect(fakeRepository.recorded.single.purpose, 'manual');
    expect(find.text('Terkirim (antre)'), findsOneWidget);
  });
}
