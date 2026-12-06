import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'app_prefs.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [ConfigModel])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {},
  );

  static QueryExecutor _openConnection() => driftDatabase(
    name: 'zephyr_database',
    native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
  );
}
