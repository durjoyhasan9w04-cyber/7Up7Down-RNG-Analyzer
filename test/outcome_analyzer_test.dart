import 'package:flutter_test/flutter_test.dart';
import 'package:seven_up_down_rng_analyzer/analysis/outcome_analyzer.dart';

void main() {
  test('parses labels', () { expect(parseOutcome('up'), Outcome.up); expect(parseOutcome('7'), Outcome.lucky7); expect(parseOutcome('down'), Outcome.down); });
  test('calculates counts and streaks', () { final s = OutcomeStats([Outcome.up, Outcome.up, Outcome.down, Outcome.lucky7]); expect(s.total, 4); expect(s.counts[Outcome.up], 2); expect(s.longestStreak, 2); expect(s.runs, 3); });
  test('transition matrix counts adjacent pairs', () { final s = OutcomeStats([Outcome.up, Outcome.down, Outcome.up]); expect(s.transitions[2][0], 1); expect(s.transitions[0][2], 1); });
  test('empty data is safe', () { final s = OutcomeStats(const []); expect(s.total, 0); expect(s.entropyBits, 0); expect(s.chiSquare, 0); });
}
