import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/resource_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'learn_hub.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE downloaded_resources (
        id TEXT PRIMARY KEY,
        title TEXT,
        description TEXT,
        fileType TEXT,
        uploaderId TEXT,
        uploaderName TEXT,
        fileUrl TEXT,
        fileSize INTEGER,
        uploadDate INTEGER,
        subject TEXT,
        localPath TEXT
      )
    ''');
  }

  Future<void> insertDownloadedResource(Resource resource, String localPath) async {
    final db = await database;
    await db.insert(
      'downloaded_resources',
      {
        'id': resource.id,
        'title': resource.title,
        'description': resource.description,
        'fileType': resource.fileType,
        'uploaderId': resource.uploaderId,
        'uploaderName': resource.uploaderName,
        'fileUrl': resource.fileUrl,
        'fileSize': resource.fileSize,
        'uploadDate': resource.uploadDate.millisecondsSinceEpoch,
        'subject': resource.subject,
        'localPath': localPath,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getDownloadedResources() async {
    final db = await database;
    return await db.query('downloaded_resources');
  }

  Future<void> deleteDownloadedResource(String id) async {
    final db = await database;
    await db.delete(
      'downloaded_resources',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}