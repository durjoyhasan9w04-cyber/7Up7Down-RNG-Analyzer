import 'package:flutter/material.dart';
import 'analysis/outcome_analyzer.dart';

void main() => runApp(const AnalyzerApp());

class AnalyzerApp extends StatelessWidget {
  const AnalyzerApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: '7 Up 7 Down Analyzer',
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, scaffoldBackgroundColor: const Color(0xFF0A110F), colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3DDC97), brightness: Brightness.dark)),
    home: const AnalyzerHome());
}

class AnalyzerHome extends StatefulWidget { const AnalyzerHome({super.key}); @override State<AnalyzerHome> createState() => _AnalyzerHomeState(); }
class _AnalyzerHomeState extends State<AnalyzerHome> {
  final input = TextEditingController();
  OutcomeStats stats = OutcomeStats(const []);
  String error = '';
  void analyze() {
    final tokens = input.text.split(RegExp(r'[\\s,;]+')).where((s) => s.isNotEmpty).toList();
    final parsed = tokens.map(parseOutcome).toList();
    if (tokens.isEmpty || parsed.any((x) => x == null)) { setState(() => error = 'Enter UP, DOWN, or 7. Separate results with spaces or commas.'); return; }
    setState(() { stats = OutcomeStats(parsed.cast<Outcome>()); error = ''; });
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('7 Up 7 Down Analyzer')), body: ListView(padding: const EdgeInsets.all(18), children: [
    const Text('PASTE HISTORICAL RESULTS', style: TextStyle(letterSpacing: 1.2, color: Color(0xFF3DDC97), fontWeight: FontWeight.bold)), const SizedBox(height: 10),
    TextField(controller: input, minLines: 4, maxLines: 8, decoration: const InputDecoration(hintText: 'UP, DOWN, 7, UP, ...', border: OutlineInputBorder())), const SizedBox(height: 8),
    FilledButton(onPressed: analyze, child: const Text('Analyze history')), if (error.isNotEmpty) Text(error, style: const TextStyle(color: Colors.orangeAccent)),
    const SizedBox(height: 18), Text('Recorded outcomes: ${stats.total}', style: Theme.of(context).textTheme.titleLarge),
    for (final o in Outcome.values) Card(child: ListTile(title: Text(o.name.toUpperCase()), trailing: Text('${stats.counts[o]}  •  ${(stats.frequency(o) * 100).toStringAsFixed(1)}%'))),
    Card(child: ListTile(title: const Text('Empirical entropy'), trailing: Text('${stats.entropyBits.toStringAsFixed(3)} bits'))),
    Card(child: ListTile(title: const Text('Longest same-outcome streak'), trailing: Text('${stats.longestStreak}'))),
    Card(child: ListTile(title: const Text('Number of runs'), trailing: Text('${stats.runs}'))),
    Card(child: ListTile(title: const Text('Chi-square vs fair dice baseline'), trailing: Text(stats.chiSquare.toStringAsFixed(3)))),
    const SizedBox(height: 12), const Text('Fair two-dice baseline: UP 41.67%, DOWN 41.67%, Lucky 7 16.67%. Historical frequency is descriptive, not a reliable prediction of the next independent roll.', style: TextStyle(color: Colors.white70)),
    const SizedBox(height: 8), const Text('This app cannot identify a casino RNG from UP/DOWN/7 labels or guarantee future outcomes.', style: TextStyle(color: Colors.orangeAccent))
  ]));
}
