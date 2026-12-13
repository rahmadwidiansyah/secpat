import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:secpat_mobile/features/patrol/domain/selfie_plan.dart';

void main() {
  group('generateSelfiePlan', () {
    test('memilih sejumlah checkpoint unik dalam rentang min..max', () {
      final plan = generateSelfiePlan(
        eligible: const ['a', 'b', 'c', 'd'],
        min: 2,
        max: 3,
        random: Random(7),
      );

      expect(plan.length, inInclusiveRange(2, 3));
      expect(plan.toSet().length, plan.length);
      expect(plan.every(const ['a', 'b', 'c', 'd'].contains), isTrue);
    });

    test('rentang dibatasi jumlah checkpoint yang eligible', () {
      final plan = generateSelfiePlan(
        eligible: const ['only'],
        min: 2,
        max: 3,
        random: Random(4),
      );

      expect(plan, ['only']);
    });

    test('tanpa checkpoint eligible -> rencana kosong', () {
      final plan = generateSelfiePlan(
        eligible: const [],
        min: 1,
        max: 2,
        random: Random(1),
      );

      expect(plan, isEmpty);
    });

    test('min > max dinormalkan', () {
      final plan = generateSelfiePlan(
        eligible: const ['a', 'b'],
        min: 5,
        max: 2,
        random: Random(2),
      );

      expect(plan.length, 2);
    });

    test('duplikat eligible tidak menghasilkan checkpoint ganda', () {
      final plan = generateSelfiePlan(
        eligible: const ['a', 'a', 'b'],
        min: 3,
        max: 3,
        random: Random(3),
      );

      expect(plan.toSet().length, plan.length);
      expect(plan.length, 2);
    });
  });
}
