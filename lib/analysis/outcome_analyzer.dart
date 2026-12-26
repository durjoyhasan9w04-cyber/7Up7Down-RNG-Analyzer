import 'dart:math' as math;

enum Outcome { down, lucky7, up }

extension OutcomeLabel on Outcome {
  String get label => switch (this) {
    Outcome.down => 'DOWN',
    Outcome.lucky7 => 'LUCKY 7',
    Outcome.up => 'UP',
  };
  double get baseline => switch (this) {
    Outcome.down || Outcome.up => 15 / 36,
    Outcome.lucky7 => 6 / 36,
  };
}

Outcome? parseOutcome(String value) {
  switch (value.trim().toLowerCase().replaceAll(RegExp(r'[_-]'), ' ')) {
    case 'd': case 'down': return Outcome.down;
    case '7': case 'lucky7': case 'lucky 7': case 'seven': return Outcome.lucky7;
    case 'u': case 'up': return Outcome.up;
    default: return null;
  }
}

class Prediction {
  const Prediction(this.probabilities, this.method, this.hasValidatedEdge);
  final List<double> probabilities;
  final String method;
  final bool hasValidatedEdge;
  List<Outcome> get ranked => Outcome.values.toList()
    ..sort((a, b) => probabilities[b.index].compareTo(probabilities[a.index]));
}

class OutcomeStats {
  OutcomeStats(List<Outcome> values) : outcomes = List.unmodifiable(values) {
    _counts = List<int>.filled(3, 0);
    for (final o in outcomes) { _counts[o.index]++; }
    _transitions = List.generate(3, (_) => List<int>.filled(3, 0));
    for (var i = 1; i < outcomes.length; i++) {
      _transitions[outcomes[i - 1].index][outcomes[i].index]++;
    }
  }

  final List<Outcome> outcomes;
  late final List<int> _counts;
  late final List<List<int>> _transitions;
  int get total => outcomes.length;
  int count(Outcome o) => _counts[o.index];
  double frequency(Outcome o) => total == 0 ? 0 : count(o) / total;
  List<List<int>> get transitions => _transitions.map((r) => List<int>.unmodifiable(r)).toList();

  double get entropyBits {
    if (total == 0) return 0;
    var h = 0.0;
    for (final o in Outcome.values) {
      final p = frequency(o);
      if (p > 0) h -= p * (math.log(p) / math.ln2);
    }
    return h;
  }

  int get longestStreak {
    if (outcomes.isEmpty) return 0;
    var best = 1, run = 1;
    for (var i = 1; i < total; i++) {
      run = outcomes[i] == outcomes[i - 1] ? run + 1 : 1;
      if (run > best) best = run;
    }
    return best;
  }

  int get runs {
    if (outcomes.isEmpty) return 0;
    var n = 1;
    for (var i = 1; i < total; i++) { if (outcomes[i] != outcomes[i - 1]) n++; }
    return n;
  }

  double get chiSquare {
    if (total == 0) return 0;
    var sum = 0.0;
    for (final o in Outcome.values) {
      final expected = total * o.baseline;
      sum += math.pow(count(o) - expected, 2) / expected;
    }
    return sum;
  }

  // Approximate p-value for chi-square with 2 degrees of freedom.
  double get chiSquarePValue => math.exp(-chiSquare / 2);

  // Dirichlet posterior mean using the fair-dice probabilities as a prior
  // with 36 prior observations. This is shrinkage, not a next-roll guarantee.
  List<double> get bayesianProbabilities => Outcome.values.map((o) =>
    (count(o) + 36 * o.baseline) / (total + 36)).toList();

  List<double> transitionProbabilities(Outcome previous) {
    final row = _transitions[previous.index];
    final rowTotal = row.reduce((a, b) => a + b);
    return Outcome.values.map((o) =>
      (row[o.index] + 12 * o.baseline) / (rowTotal + 12)).toList();
  }

  // Four independent probability experts. This helper never looks beyond
  // the supplied prefix, so it is safe for chronological online calibration.
  static List<List<double>> _expertProbabilities(List<Outcome> history) {
    final stats = OutcomeStats(history);
    final baseline = Outcome.values.map((o) => o.baseline).toList();
    final recent = history.skip(math.max(0, history.length - 30).toInt()).toList();
    final recentCounts = List<int>.filled(3, 0);
    for (final o in recent) { recentCounts[o.index]++; }
    final recentP = Outcome.values.map((o) =>
      (recentCounts[o.index] + 18 * o.baseline) / (recent.length + 18)).toList();
    final first = history.isEmpty ? baseline : stats.transitionProbabilities(history.last);
    var second = baseline;
    if (history.length >= 3) {
      final a = history[history.length - 2].index;
      final b = history.last.index;
      final counts = List<int>.filled(3, 0);
      for (var i = 2; i < history.length; i++) {
        if (history[i - 2].index == a && history[i - 1].index == b) {
          counts[history[i].index]++;
        }
      }
      final n = counts.reduce((x, y) => x + y);
      second = Outcome.values.map((o) =>
        (counts[o.index] + 18 * o.baseline) / (n + 18)).toList();
    }
    return [stats.bayesianProbabilities, recentP, first, second];
  }

  // The ensemble learns which probability expert has performed best on its
  // own previous one-step-ahead forecasts. Only past observations are used.
  // Online calibration can adapt to a stable bias, but cannot guarantee gains.
  Prediction get candidatePrediction {
    final baseline = Outcome.values.map((o) => o.baseline).toList();
    if (total < 12) {
      return Prediction(baseline, 'Fair-dice baseline (collecting history)', false);
    }

    final losses = List<double>.filled(4, 0);
    var calibrationRounds = 0;
    final start = math.max(12, total - 250).toInt();
    for (var t = start; t < total; t++) {
      final experts = _expertProbabilities(outcomes.sublist(0, t));
      final actual = outcomes[t].index;
      for (var e = 0; e < experts.length; e++) {
        losses[e] -= math.log(experts[e][actual].clamp(1e-12, 1.0));
      }
      calibrationRounds++;
    }

    final currentExperts = _expertProbabilities(outcomes);
    final minLoss = calibrationRounds == 0 ? 0.0 :
      losses.map((v) => v / calibrationRounds).reduce((a, b) => a < b ? a : b);
    final weights = List<double>.generate(4, (i) {
      if (calibrationRounds < 10 && i == 3) return 0;
      return math.exp(-1.5 * ((calibrationRounds == 0 ? 0 : losses[i] / calibrationRounds) - minLoss));
    });
    // Do not let the two-step expert dominate until the current context has
    // appeared often enough to estimate its conditional distribution.
    var contextCount = 0;
    if (total >= 3) {
      final a = outcomes[total - 2].index;
      final b = outcomes.last.index;
      for (var i = 2; i < total; i++) {
        if (outcomes[i - 2].index == a && outcomes[i - 1].index == b) contextCount++;
      }
    }
    if (contextCount < 8) weights[3] = 0;
    final weightTotal = weights.reduce((a, b) => a + b);
    final raw = List<double>.generate(3, (i) {
      var value = 0.0;
      for (var e = 0; e < 4; e++) {
        value += weights[e] * currentExperts[e][i];
      }
      return value / weightTotal;
    });

    // Shrink weak evidence toward the known fair-dice probabilities.
    final evidence = total / (total + 120.0);
    final mixed = List<double>.generate(3, (i) =>
      (1 - evidence) * baseline[i] + evidence * raw[i]);
    final sum = mixed.reduce((a, b) => a + b);
    return Prediction(mixed.map((p) => p / sum).toList(),
      'Online-calibrated ensemble: Bayesian + recent + 1-step + 2-step', false);
  }

  // Chronological one-step-ahead validation. Each forecast uses only prior data.
  Map<String, double> walkForward({int minimumTraining = 30}) {
    if (total <= minimumTraining) return {'tested': 0, 'accuracy': 0, 'baselineAccuracy': 0, 'logLoss': 0};
    var correct = 0;
    var baselineCorrect = 0.0;
    var loss = 0.0;
    var tested = 0;
    for (var i = minimumTraining; i < total; i++) {
      final history = OutcomeStats(outcomes.sublist(0, i));
      final prediction = history.candidatePrediction.probabilities;
      final actual = outcomes[i];
      if (history.candidatePrediction.ranked.first == actual) correct++;
      // A fair baseline has a tie between UP and DOWN; random tie-breaking
      // has expected top-pick accuracy of 41.67% on fair outcomes.
      if (actual != Outcome.lucky7) baselineCorrect += 0.5;
      loss -= math.log(prediction[actual.index].clamp(1e-12, 1.0));
      tested++;
    }
    return {
      'tested': tested.toDouble(),
      'accuracy': correct / tested,
      'baselineAccuracy': baselineCorrect / tested,
      'logLoss': loss / tested,
    };
  }

  List<Outcome> get historicalRanking => Outcome.values.toList()
    ..sort((a, b) => count(b).compareTo(count(a)));
}
