import 'dart:math' as math;

/// Chooses the random selfie challenge checkpoints for one patrol session.
///
/// The plan is generated on device so a patrol can start offline. The server
/// re-validates count and eligibility, so this function only has to be
/// reasonable: distinct ids, inside the route's `[min, max]` bounds, and never
/// more than the eligible pool.
List<String> generateSelfiePlan({
  required List<String> eligible,
  required int min,
  required int max,
  math.Random? random,
}) {
  final pool = eligible.toSet().toList();
  if (pool.isEmpty) return const [];

  final upperBound = math.min(max, pool.length);
  if (upperBound <= 0) return const [];

  final lowerBound = math.min(min, upperBound);
  final rng = random ?? math.Random.secure();

  final count = lowerBound >= upperBound
      ? upperBound
      : lowerBound + rng.nextInt(upperBound - lowerBound + 1);

  pool.shuffle(rng);
  return pool.take(count).toList();
}
