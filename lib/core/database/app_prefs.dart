import 'dart:async';
import 'package:drift/drift.dart';

import 'app_database.dart';

class ConfigModel extends Table {
  IntColumn get id => integer().autoIncrement()();
  BoolColumn get isAgreement => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class AppPrefs {
  final AppDatabase _db;
  late ConfigModelData _data;

  AppPrefs._(this._db);

  static Future<AppPrefs> create(AppDatabase db) async {
    final prefs = AppPrefs._(db);
    final rows = await db.select(db.configModel).get();
    if (rows.isEmpty) {
      final id = await db.into(db.configModel).insert(ConfigModelCompanion.insert());
      prefs._data = ConfigModelData(id: id, isAgreement: false);
    } else {
      prefs._data = rows.first;
    }
    return prefs;
  }

  bool get isAgreement => _data.isAgreement;
  set isAgreement(bool value) => unawaited(setAgreement(value));

  Future<void> setAgreement(bool value) async {
    if (_data.isAgreement == value) return;
    _data = _data.copyWith(isAgreement: value);
    await _db.update(_db.configModel).replace(_data);
  }
}
