import 'dart:async';
import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class Person {
  final int? id;
  final String name;
  final String? duaText;
  final bool isAlive;
  final int prayerCount;
  final DateTime lastPrayerDate;
  final DateTime createdAt;
  final bool isPinned;

  Person({
    this.id,
    required this.name,
    this.duaText,
    required this.isAlive,
    this.prayerCount = 0,
    DateTime? lastPrayerDate,
    DateTime? createdAt,
    this.isPinned = false,
  })  : lastPrayerDate = lastPrayerDate ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'duaText': duaText,
      'isAlive': isAlive ? 1 : 0,
      'prayerCount': prayerCount,
      'lastPrayerDate': lastPrayerDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'isPinned': isPinned ? 1 : 0,
    };
  }

  factory Person.fromMap(Map<String, dynamic> map) {
    return Person(
      id: map['id'],
      name: map['name'],
      duaText: map['duaText'],
      isAlive: map['isAlive'] == 1,
      prayerCount: map['prayerCount'],
      lastPrayerDate: DateTime.parse(map['lastPrayerDate']),
      createdAt: DateTime.parse(map['createdAt']),
      isPinned: map['isPinned'] == 1,
    );
  }
}

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, 'pary_database.db');
    
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE persons(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        duaText TEXT,
        isAlive INTEGER NOT NULL,
        prayerCount INTEGER NOT NULL DEFAULT 0,
        lastPrayerDate TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        isPinned INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE persons ADD COLUMN isPinned INTEGER NOT NULL DEFAULT 0');
    }
  }

  // Add a new person
  Future<int> insertPerson(Person person) async {
    Database db = await database;
    return await db.insert('persons', person.toMap());
  }

  // Get all persons
  Future<List<Person>> getPersons() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'persons',
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Person.fromMap(maps[i]));
  }

  // Get persons by alive status
  Future<List<Person>> getPersonsByAliveStatus(bool isAlive) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'persons',
      where: 'isAlive = ?',
      whereArgs: [isAlive ? 1 : 0],
    );
    return List.generate(maps.length, (i) => Person.fromMap(maps[i]));
  }

  // Update a person
  Future<int> updatePerson(Person person) async {
    Database db = await database;
    return await db.update(
      'persons',
      person.toMap(),
      where: 'id = ?',
      whereArgs: [person.id],
    );
  }

  // Delete a person
  Future<int> deletePerson(int id) async {
    Database db = await database;
    return await db.delete(
      'persons',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Check if a person with a given name exists
  Future<bool> personExists(String name) async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'persons',
      where: 'name = ?',
      whereArgs: [name.trim()],
    );
    return maps.isNotEmpty;
  }

  // Increment prayer count for a person
  Future<void> incrementPrayerCount(int personId) async {
    Database db = await database;
    await db.rawUpdate('''
      UPDATE persons 
      SET prayerCount = prayerCount + 1, 
          lastPrayerDate = ?
      WHERE id = ?
    ''', [DateTime.now().toIso8601String(), personId]);
  }

  // Get pinned persons
  Future<List<Person>> getPinnedPersons() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'persons',
      where: 'isPinned = ?',
      whereArgs: [1],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Person.fromMap(maps[i]));
  }

  // Toggle pin status for a person
  Future<int> togglePersonPin(int personId) async {
    Database db = await database;
    
    // First get the current pin status
    List<Map<String, dynamic>> result = await db.query(
      'persons',
      columns: ['isPinned'],
      where: 'id = ?',
      whereArgs: [personId],
    );
    
    if (result.isEmpty) return 0;
    
    int currentPinStatus = result.first['isPinned'] as int;
    int newPinStatus = currentPinStatus == 1 ? 0 : 1;
    
    return await db.update(
      'persons',
      {'isPinned': newPinStatus},
      where: 'id = ?',
      whereArgs: [personId],
    );
  }

  // Set pin status for a person
  Future<int> setPinStatus(int personId, bool isPinned) async {
    Database db = await database;
    return await db.update(
      'persons',
      {'isPinned': isPinned ? 1 : 0},
      where: 'id = ?',
      whereArgs: [personId],
    );
  }

  // Close the database
  Future<void> close() async {
    Database db = await database;
    db.close();
  }
}
