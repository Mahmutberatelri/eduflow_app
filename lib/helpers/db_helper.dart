import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('oders_v40.db');
    return _database!;
  }


  static Future<List<Map<String, dynamic>>> tumDersleriGetirStatik() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'oders_v40.db');
    final db = await openDatabase(path);
    return await db.rawQuery('''
      SELECT 
        dersler.*, 
        ogrenciler.adSoyad 
      FROM dersler 
      LEFT JOIN ogrenciler ON dersler.ogrenciId = ogrenciler.id
    ''');
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ogrenciler (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        adSoyad TEXT NOT NULL,
        veliIletisim TEXT,
        dersBasiUcret REAL NOT NULL,
        kayitTarihi TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE dersler (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ogrenciId INTEGER,
        tarihSaat TEXT NOT NULL,
        durum TEXT DEFAULT 'Planlandı',
        islenenKonu TEXT,
        odev TEXT,
        FOREIGN KEY (ogrenciId) REFERENCES ogrenciler (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE odemeler (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ogrenciId INTEGER,
        miktar REAL NOT NULL,
        tarih TEXT NOT NULL,
        aciklama TEXT,
        FOREIGN KEY (ogrenciId) REFERENCES ogrenciler (id) ON DELETE CASCADE
      )
    ''');
  }

  // ... (Geri kalan CRUD metodların aynı kalacak)
  Future<int> ogrenciEkle(Map<String, dynamic> row) async { final db = await instance.database; return await db.insert('ogrenciler', row); }
  Future<List<Map<String, dynamic>>> tumOgrencileriGetir() async { final db = await instance.database; return await db.query('ogrenciler', orderBy: 'adSoyad'); }
  Future<int> ogrenciGuncelle(int id, Map<String, dynamic> row) async { final db = await instance.database; return await db.update('ogrenciler', row, where: 'id = ?', whereArgs: [id]); }
  Future<int> ogrenciSil(int id) async { final db = await instance.database; return await db.delete('ogrenciler', where: 'id = ?', whereArgs: [id]); }
  Future<int> dersEkle(Map<String, dynamic> row) async { final db = await instance.database; return await db.insert('dersler', row); }
  Future<List<Map<String, dynamic>>> tumDersleriGetir() async { final db = await instance.database; return await db.rawQuery('SELECT dersler.*, ogrenciler.adSoyad, ogrenciler.dersBasiUcret FROM dersler LEFT JOIN ogrenciler ON dersler.ogrenciId = ogrenciler.id ORDER BY dersler.tarihSaat ASC'); }
  Future<int> dersGuncelle(int id, String yeniDurum) async { final db = await instance.database; return await db.update('dersler', {'durum': yeniDurum}, where: 'id = ?', whereArgs: [id]); }
  Future<int> odemeEkle(Map<String, dynamic> row) async { final db = await instance.database; return await db.insert('odemeler', row); }
  Future<List<Map<String, dynamic>>> tumOdemeleriGetir() async { final db = await instance.database; return await db.rawQuery('SELECT odemeler.*, ogrenciler.adSoyad FROM odemeler LEFT JOIN ogrenciler ON odemeler.ogrenciId = ogrenciler.id ORDER BY odemeler.tarih DESC'); }
}