import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Small on-device SQLite store for the offline demo.
///
/// The payload is kept as JSON so the demo can evolve its Dart model without
/// losing existing records. Each row is still a real SQLite record and the
/// replacement is transactional, so logout/login never clears the data.
class LocalInventoryDatabase {
  LocalInventoryDatabase._();

  static final LocalInventoryDatabase instance = LocalInventoryDatabase._();
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final databasesPath = await getDatabasesPath();
    final dbPath = path.join(databasesPath, 'saleverse_admin.sqlite');
    final opened = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE stock_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            payload TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE catalog_products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            payload TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    _database = opened;
    return opened;
  }

  Future<List<String>> loadStockEntryPayloads() async {
    final db = await database;
    final rows = await db.query('stock_entries', orderBy: 'id DESC');
    return rows.map((row) => row['payload']).whereType<String>().toList();
  }

  Future<void> replaceStockEntries(List<String> payloads) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('stock_entries');
      final batch = txn.batch();
      for (final payload in payloads) {
        batch.insert('stock_entries', <String, Object?>{
          'payload': payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<String>> loadCatalogProductPayloads() async {
    final db = await database;
    final rows = await db.query('catalog_products', orderBy: 'id ASC');
    return rows.map((row) => row['payload']).whereType<String>().toList();
  }

  Future<void> replaceCatalogProducts(List<String> payloads) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('catalog_products');
      final batch = txn.batch();
      for (final payload in payloads) {
        batch.insert('catalog_products', <String, Object?>{
          'payload': payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      await batch.commit(noResult: true);
    });
  }
}
