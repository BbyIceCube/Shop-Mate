import 'dart:io' show Directory, Platform;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Resolves the platform-appropriate SQLite [DatabaseFactory] and file path,
/// keeping `ShopCalculator` desktop storage and `inMemoryDatabasePath` in tests identical.
Future<({DatabaseFactory factory, String path})> resolveDatabaseLocation(
  String fileName,
) async {
  final DatabaseFactory factory;
  final String path;

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    factory = Platform.environment.containsKey('FLUTTER_TEST')
        ? databaseFactoryFfiNoIsolate
        : databaseFactoryFfi;

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      path = inMemoryDatabasePath;
    } else if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'] ?? '.';
      final dir = Directory(p.join(localAppData, 'ShopCalculator'));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      path = p.join(dir.path, fileName);
    } else {
      final dbPath = await factory.getDatabasesPath();
      path = p.join(dbPath, fileName);
    }
  } else {
    factory = databaseFactorySqflitePlugin;
    final dbPath = await factory.getDatabasesPath();
    path = p.join(dbPath, fileName);
  }

  return (factory: factory, path: path);
}

/// Applies SQLite WAL mode and normal sync on non-test runs.
Future<void> configureSqliteWal(Database db, {bool includeSynchronous = false}) async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return;
  try {
    await db.rawQuery('PRAGMA journal_mode = WAL;');
    if (includeSynchronous) {
      await db.execute('PRAGMA synchronous = NORMAL;');
    }
  } catch (e) {
    debugPrint('Database PRAGMA configuration warning: $e');
  }
}
