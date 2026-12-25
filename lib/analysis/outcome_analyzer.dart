enum Outcome { down, lucky7, up }

Outcome? parseOutcome(String value) {
  switch (value.trim().toLowerCase()) {
    case 'd': case 'down': return Outcome.down;
    case '7': case 'lucky7': case 'lucky 7': case 'seven': return Outcome.lucky7;
    case 'u': case 'up': return Outcome.up;
    default: return null;
  }
}

class OutcomeStats {
  OutcomeStats(this.outcomes)
      : counts = {for (final o in Outcome.values) o: outcomes.where((x) => x == o).length};
  final List<Outcome> outcomes;
  final Map<Outcome, int> counts;
  int get total => outcomes.length;
  double frequency(Outcome o) => total == 0 ? 0 : counts[o]! / total;
  double get entropyBits {
    if (total == 0) return 0;
    var h = 0.0;
    for (final o in Outcome.values) {
      final p = frequency(o);
      if (p > 0) h -= p * (p.log() / 0.6931471805599453);
    }
    return h;
  }
  int get longestStreak {
    if (outcomes.isEmpty) return 0;
    var best = 1, run = 1;
    for (var i = 1; i < outcomes.length; i++) {
      if (outcomes[i] == outcomes[i - 1]) { run++; } else { run = 1; }
      if (run > best) best = run;
    }
    return best;
  }
  int get runs {
    if (outcomes.isEmpty) return 0;
    var n = 1;
    for (var i = 1; i < outcomes.length; i++) { if (outcomes[i] != outcomes[i - 1]) n++; }
    return n;
  }
  List<List<int>> get transitions {
    final matrix = List.generate(3, (_) => List.filled(3, 0));
    for (var i = 1; i < outcomes.length; i++) {
      matrix[outcomes[i - 1].index][outcomes[i].index]++;
    }
    return matrix;
  }
  double get chiSquare {
    if (total == 0) return 0;
    const expected = [15 / 36, 6 / 36, 15 / 36];
    var sum = 0.0;
    for (final o in Outcome.values) {
      final e = total * expected[o.index];
      final d = counts[o]! - e;
      sum += d * d / e;
    }
    return sum;
  }
  List<Outcome> get historicalRanking => Outcome.values.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
}

extension on double { double log() => _ln(this); }
double _ln(double x) {
  // Natural logarithm using dart:math.
  return _mathLog(x);
}
