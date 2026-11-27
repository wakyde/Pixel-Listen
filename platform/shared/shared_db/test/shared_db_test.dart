import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_db/shared_db.dart';

void main() {
  test('AppDatabase schema is at v4 and registers core tables', () {
    // LazyDatabase never opens a connection unless a query runs,
    // so this stays a pure in-memory schema check.
    final db = AppDatabase(
      LazyDatabase(() async => throw StateError('no IO in this test')),
    );

    expect(db.schemaVersion, 4);
    final names = db.allTables.map((t) => t.entityName).toSet();
    expect(names, containsAll(['favorites', 'flashcards', 'sync_status']));
  });
}