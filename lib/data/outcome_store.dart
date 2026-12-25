import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../analysis/outcome_analyzer.dart';

class OutcomeStore {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(p.join(root, 'seven_up_down.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE outcomes (id INTEGER PRIMARY KEY AUTOINCREMENT, value INTEGER NOT NULL CHECK(value BETWEEN 0 AND 2), created_at TEXT NOT NULL)');
      });
    return _db!;
  }

  Future<List<Outcome>> load() async {
    final rows = await (await database).query('outcomes', orderBy: 'id ASC');
    return rows.map((r) => Outcome.values[r['value'] as int]).toList();
  }

  Future<void> add(Outcome outcome) async {
    await (await database).insert('outcomes', {
      'value': outcome.index, 'created_at': DateTime.now().toUtc().toIso8601String(),
    });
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

  Future<void> clear() async => (await database).delete('outcomes');

  Future<String> exportCsv() async {
    final values = await load();
    return 'index,outcome\n' + values.asMap().entries
      .map((e) => '${e.key + 1},${e.value.label}').join('\n');
  }
}
