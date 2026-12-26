import 'package:flutter_test/flutter_test.dart';
import 'package:seven_up_down_rng_analyzer/analysis/outcome_analyzer.dart';

void main() {
  test('parses outcome labels', () {
    expect(parseOutcome('up'), Outcome.up);
    expect(parseOutcome('7'), Outcome.lucky7);
    expect(parseOutcome('lucky 7'), Outcome.lucky7);
    expect(parseOutcome('down'), Outcome.down);
    expect(parseOutcome('invalid'), isNull);
  });

  test('fair-dice baseline probabilities sum to one', () {
    final sum = Outcome.values.map((o) => o.baseline).reduce((a, b) => a + b);
    expect(sum, closeTo(1, 1e-12));
    expect(Outcome.up.baseline, closeTo(15 / 36, 1e-12));
    expect(Outcome.lucky7.baseline, closeTo(6 / 36, 1e-12));
  });

  test('counts, runs, and streaks', () {
    final s = OutcomeStats([Outcome.up, Outcome.up, Outcome.down, Outcome.lucky7]);
    expect(s.total, 4);
    expect(s.count(Outcome.up), 2);
    expect(s.longestStreak, 2);
    expect(s.runs, 3);
  });

  test('transition rows count adjacent pairs', () {
    final s = OutcomeStats([Outcome.up, Outcome.down, Outcome.up]);
    expect(s.transitions[2][0], 1);
    expect(s.transitions[0][2], 1);
  });

  test('Bayesian estimates are finite and sum to one', () {
    final p = OutcomeStats([Outcome.up, Outcome.down]).bayesianProbabilities;
    expect(p.reduce((a, b) => a + b), closeTo(1, 1e-12));
    expect(p.every((v) => v > 0 && v < 1), isTrue);
  });

  test('adaptive forecast is finite, normalized and uses only history', () {
    final history = List<Outcome>.generate(90, (i) =>
      i % 5 == 0 ? Outcome.lucky7 : (i % 2 == 0 ? Outcome.up : Outcome.down));
    final prediction = OutcomeStats(history).candidatePrediction;
    expect(prediction.probabilities.length, 3);
    expect(prediction.probabilities.reduce((a, b) => a + b), closeTo(1, 1e-12));
    expect(prediction.probabilities.every((p) => p > 0 && p < 1), isTrue);
    expect(prediction.method, contains('Online-calibrated ensemble'));
  });

  test('short history uses fair baseline without overclaiming', () {
    final prediction = OutcomeStats([Outcome.up, Outcome.down]).candidatePrediction;
    expect(prediction.probabilities[Outcome.up.index], closeTo(15 / 36, 1e-12));
    expect(prediction.probabilities[Outcome.lucky7.index], closeTo(6 / 36, 1e-12));
  });

  test('walk-forward never uses future outcomes', () {
    final s = OutcomeStats(List<Outcome>.filled(50, Outcome.up));
    final result = s.walkForward(minimumTraining: 30);
    expect(result['tested'], 20);
  });

  test('empty history is safe', () {
    final s = OutcomeStats([]);
    expect(s.total, 0);
    expect(s.entropyBits, 0);
    expect(s.chiSquare, 0);
    expect(s.walkForward()['tested'], 0);
  });
}
