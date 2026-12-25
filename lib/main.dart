// Keep the stable Flutter Material API available across current SDK channels.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'analysis/outcome_analyzer.dart';
import 'data/outcome_store.dart';

void main() => runApp(const AnalyzerApp());

class AnalyzerApp extends StatelessWidget {
  const AnalyzerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '7 Up 7 Down Research',
    theme: ThemeData(
      useMaterial3: true, brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0A110F),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3DDC97), brightness: Brightness.dark),
      cardTheme: const CardThemeData(color: Color(0xFF111B18)),
    ),
    home: const AnalyzerHome(),
  );
}

class AnalyzerHome extends StatefulWidget {
  const AnalyzerHome({super.key});
  @override State<AnalyzerHome> createState() => _AnalyzerHomeState();
}

class _AnalyzerHomeState extends State<AnalyzerHome> {
  final _store = OutcomeStore();
  final _input = TextEditingController();
  List<Outcome> _outcomes = [];
  String _message = 'Loading local history…';
  bool _busy = true;

  OutcomeStats get _stats => OutcomeStats(_outcomes);

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final values = await _store.load(); if (!mounted) return; setState(() { _outcomes = values; _busy = false; _message = ''; }); }
    catch (e) { if (mounted) setState(() { _busy = false; _message = 'Database error: $e'; }); }
  }

  Future<void> _add(Outcome o) async {
    await _store.add(o);
    if (!mounted) return;
    setState(() { _outcomes = [..._outcomes, o]; _message = 'Saved ${o.label}'; });
  }

  Future<void> _import() async {
    final tokens = _input.text.split(RegExp(r'[,;\s]+')).where((s) => s.isNotEmpty).toList();
    final parsed = tokens.map(parseOutcome).toList();
    if (tokens.isEmpty || parsed.any((o) => o == null)) {
      setState(() => _message = 'Import cancelled: use only UP, DOWN or 7 labels.');
      return;
    }
    await _store.importOutcomes(parsed.cast<Outcome>());
    if (!mounted) return;
    setState(() { _outcomes = [..._outcomes, ...parsed.cast<Outcome>()]; _input.clear(); _message = 'Imported ${tokens.length} results.'; });
  }

  Future<void> _export() async {
    final csv = await _store.exportCsv();
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('CSV export'),
      content: SizedBox(width: 500, child: SingleChildScrollView(child: SelectableText(csv))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  Future<void> _clear() async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete all history?'),
      content: const Text('This permanently deletes locally stored outcomes.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))],
    ));
    if (yes != true) return;
    await _store.clear();
    if (mounted) setState(() { _outcomes = []; _message = 'History cleared.'; });
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    final pred = s.candidatePrediction;
    final validation = s.walkForward();
    return Scaffold(
      appBar: AppBar(title: const Text('7 Up 7 Down Research'), actions: [
        IconButton(tooltip: 'Export CSV', onPressed: _export, icon: const Icon(Icons.download)),
        IconButton(tooltip: 'Clear history', onPressed: _clear, icon: const Icon(Icons.delete_outline)),
      ]),
      body: _busy ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16), children: [
          _section('RECORD NEW OUTCOME'),
          Row(children: [
            for (final o in Outcome.values) Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FilledButton(onPressed: () => _add(o), child: Text(o.label)),
            )),
          ]),
          const SizedBox(height: 16),
          _section('IMPORT HISTORY'),
          TextField(controller: _input, minLines: 2, maxLines: 5,
            decoration: const InputDecoration(hintText: 'Paste UP, DOWN, 7, UP…', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: _import, icon: const Icon(Icons.upload_file), label: const Text('Import results')),
          if (_message.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_message, style: const TextStyle(color: Color(0xFF3DDC97)))),
          _section('HISTORY OVERVIEW'),
          _metric('Recorded outcomes', '${s.total}'),
          for (final o in Outcome.values) _metric(o.label, '${s.count(o)}  •  ${(s.frequency(o) * 100).toStringAsFixed(2)}%  (baseline ${(o.baseline * 100).toStringAsFixed(2)}%)'),
          _metric('Empirical entropy', '${s.entropyBits.toStringAsFixed(3)} bits / max 1.585'),
          _metric('Longest streak', '${s.longestStreak}'),
          _metric('Runs', '${s.runs}'),
          _metric('Chi-square statistic', s.chiSquare.toStringAsFixed(3)),
          _metric('Chi-square p-value (approx.)', s.chiSquarePValue.toStringAsFixed(4)),
          _section('RESEARCH CANDIDATE'),
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(pred.method, style: const TextStyle(color: Color(0xFF3DDC97), fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final o in pred.ranked) _metric(o.label, '${(pred.probabilities[o.index] * 100).toStringAsFixed(2)}%'),
            const Text('These are smoothed research estimates, not validated next-round odds. No exact prediction is possible from categorical history alone.', style: TextStyle(color: Colors.orangeAccent)),
          ]))),
          _section('WALK-FORWARD VALIDATION'),
          _metric('Tested forecasts', validation['tested']!.toInt().toString()),
          _metric('Candidate top-pick accuracy', '${(validation['accuracy']! * 100).toStringAsFixed(2)}%'),
          _metric('Fixed baseline top-pick accuracy', '${(validation['baselineAccuracy']! * 100).toStringAsFixed(2)}%'),
          _metric('Mean log loss (lower is better)', validation['logLoss']!.toStringAsFixed(4)),
          const Text('A model is not considered predictive merely because it fits past results. Require a larger untouched holdout and repeatable improvement before claiming an edge.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(text, style: const TextStyle(color: Color(0xFF3DDC97), letterSpacing: 1.1, fontWeight: FontWeight.bold)),
  );
  Widget _metric(String label, String value) => Card(child: ListTile(
    dense: true, title: Text(label), trailing: Text(value, textAlign: TextAlign.end),
  ));
}
