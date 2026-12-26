import 'dart:convert';
import 'dart:math' as math;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../analysis/outcome_analyzer.dart';

class OutcomeStore {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(p.join(root, 'seven_up_down.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE outcomes (id INTEGER PRIMARY KEY AUTOINCREMENT, value INTEGER NOT NULL CHECK(value BETWEEN 0 AND 2), created_at TEXT NOT NULL)');
        await _createForecasts(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createForecasts(db);
      });
    return _db!;
  }

  Future<void> _createForecasts(DatabaseExecutor db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS forecasts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      probabilities TEXT NOT NULL,
      method TEXT NOT NULL,
      created_at TEXT NOT NULL,
      actual_value INTEGER,
      resolved_at TEXT
    )''');
  }

  Future<List<Outcome>> load() async {
    final rows = await (await database).query('outcomes', orderBy: 'id ASC');
    return rows.map((r) => Outcome.values[r['value'] as int]).toList();
  }

  Future<void> add(Outcome outcome) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('outcomes', {
        'value': outcome.index, 'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      final pending = await txn.query('forecasts', where: 'actual_value IS NULL',
        orderBy: 'id DESC', limit: 1);
      if (pending.isNotEmpty) {
        await txn.update('forecasts', {
          'actual_value': outcome.index,
          'resolved_at': DateTime.now().toUtc().toIso8601String(),
        }, where: 'id = ?', whereArgs: [pending.first['id']]);
      }
    });
  }

  Future<int> saveForecast(Prediction prediction) async {
    final db = await database;
    return db.insert('forecasts', {
      'probabilities': jsonEncode(prediction.probabilities),
      'method': prediction.method,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> recentForecasts({int limit = 10}) async {
    return (await database).query('forecasts', orderBy: 'id DESC', limit: limit);
  }

  Future<Map<String, double>> forecastPerformance() async {
    final rows = await (await database).query('forecasts',
      columns: ['probabilities', 'actual_value'],
      where: 'actual_value IS NOT NULL');
    if (rows.isEmpty) return {'tested': 0, 'accuracy': 0, 'logLoss': 0, 'brier': 0};
    var correct = 0;
    var loss = 0.0;
    var brier = 0.0;
    for (final row in rows) {
      final p = (jsonDecode(row['probabilities'] as String) as List)
          .map((v) => (v as num).toDouble()).toList();
      final actual = row['actual_value'] as int;
      final top = p.indexOf(p.reduce((a, b) => a > b ? a : b));
      if (top == actual) correct++;
      loss -= math.log(p[actual].clamp(1e-12, 1.0));
      for (var i = 0; i < 3; i++) {
        final error = p[i] - (i == actual ? 1.0 : 0.0);
        brier += error * error;
      }
    }
    final n = rows.length.toDouble();
    return {'tested': n, 'accuracy': correct / n, 'logLoss': loss / n, 'brier': brier / n};
  }

  Future<int> resolvedForecastCount() async {
    final rows = await (await database).rawQuery(
      'SELECT COUNT(*) AS n FROM forecasts WHERE actual_value IS NOT NULL');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<int> importOutcomes(List<Outcome> values) async {
    final db = await database;
    return db.transaction((txn) async {
      final batch = txn.batch();
      final now = DateTime.now().toUtc().toIso8601String();
      for (final value in values) {
        batch.insert('outcomes', {'value': value.index, 'created_at': now});
      }
      await batch.commit(noResult: true);
      return values.length;
    });
  }

  Future<void> clear() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('outcomes');
      await txn.delete('forecasts');
    });
  }

  Future<String> exportCsv() async {
    final values = await load();
    return 'index,outcome\\n${values.asMap().entries.map((e) => '${e.key + 1},${e.value.label}').join('\\n')}';
  }
}
