import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:pary/services/notification_service.dart';

class DuaDatabase {
  static final DuaDatabase instance = DuaDatabase._init();
  static Database? _database;

  DuaDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('duas.db');
    return _database!;
  }

  // Update person_name for all duas when person name changes
  Future<int> updatePersonNameInDuas(String oldName, String newName) async {
    try {
      final db = await instance.database;
      return await db.update(
        'custom_duas',
        {'person_name': newName},
        where: 'person_name = ?',
        whereArgs: [oldName],
      );
    } catch (e) {
      // Log and rethrow to allow caller to handle if needed
      rethrow;
    }
  }

  // Toggle pin status for a dua
  Future<void> toggleDuaPin(int duaId) async {
    final db = await instance.database;

    // Get current pin status
    final result = await db.query(
      'custom_duas',
      columns: ['isPinned'],
      where: 'id = ?',
      whereArgs: [duaId],
    );

    if (result.isNotEmpty) {
      final currentStatus = result.first['isPinned'] as int;
      final newStatus = currentStatus == 1 ? 0 : 1;

      await db.update(
        'custom_duas',
        {'isPinned': newStatus},
        where: 'id = ?',
        whereArgs: [duaId],
      );
    }
  }

  Future<Database> _initDB(String filePath) async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);

      // Check if database exists
      bool dbExists = await databaseExists(path);

      if (!dbExists) {
        try {
          await Directory(dirname(path)).create(recursive: true);
        } catch (e) {
          // Directory creation error handled silently
        }
      }

      return await openDatabase(
        path,
        version: 6, // Current database version
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
        onOpen: (db) {
          // Database opened successfully
        },
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      );
    } catch (e) {
      // Try to delete and recreate the database if there's an error
      try {
        final dbPath = await getDatabasesPath();
        final path = join(dbPath, filePath);
        await deleteDatabase(path);
      } catch (deleteError) {
        // Error deleting corrupted database handled silently
      }
      rethrow;
    }
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {

    // Use a batch for all operations
    final batch = db.batch();

    try {
      if (oldVersion < 2) {
        try {
          await db.execute('ALTER TABLE custom_duas ADD COLUMN last_read TEXT');
        } catch (e) {
          // Error adding last_read column (may already exist)
        }
      }

      if (oldVersion < 3) {

        // Check if columns exist before adding them
        final columns = await db.rawQuery('PRAGMA table_info(custom_duas)');
        final columnNames = columns
            .map((c) => c['name'].toString().toLowerCase())
            .toList();

        if (!columnNames.contains('reminder_days')) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN reminder_days TEXT',
          );
        }

        if (!columnNames.contains('reminder_time')) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN reminder_time TEXT',
          );
        }

        if (!columnNames.contains('read_count')) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN read_count INTEGER DEFAULT 0',
          );
        }

        if (!columnNames.contains('last_read_date')) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN last_read_date TEXT',
          );
        }

        if (!columnNames.contains('read_dates')) {
          batch.execute('ALTER TABLE custom_duas ADD COLUMN read_dates TEXT');
        }

      }

      if (oldVersion < 4) {

        // Check if isPinned column exists
        final columns = await db.rawQuery('PRAGMA table_info(custom_duas)');
        final hasPinnedColumn = columns.any(
          (column) => column['name'] == 'isPinned',
        );

        if (!hasPinnedColumn) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN isPinned INTEGER DEFAULT 0',
          );
        }

      }

      if (oldVersion < 5) {

        // Check if notifications_enabled column exists
        final columns = await db.rawQuery('PRAGMA table_info(custom_duas)');
        final hasNotificationsEnabledColumn = columns.any(
          (column) => column['name'] == 'notifications_enabled',
        );

        if (!hasNotificationsEnabledColumn) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN notifications_enabled INTEGER DEFAULT 1',
          );
        }

      }

      if (oldVersion < 6) {

        // Check if is_notification_only column exists
        final columns = await db.rawQuery('PRAGMA table_info(custom_duas)');
        final hasNotificationOnlyColumn = columns.any(
          (column) => column['name'] == 'is_notification_only',
        );

        if (!hasNotificationOnlyColumn) {
          batch.execute(
            'ALTER TABLE custom_duas ADD COLUMN is_notification_only INTEGER DEFAULT 0',
          );
        }

      }

      // Commit the batch
      await batch.commit(noResult: true);
    } catch (e) {
      // If batch fails, try individual operations as a fallback
      try {
        await _handleIndividualUpgrades(db, oldVersion, newVersion);
      } catch (e2) {
        rethrow;
      }
    }
  }

  Future<void> _createDB(Database db, int version) async {
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS custom_duas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          content TEXT NOT NULL,
          time TEXT NOT NULL,
          person_name TEXT,
          created_at TEXT NOT NULL,
          last_read TEXT,
          reminder_days TEXT,
          reminder_time TEXT,
          read_count INTEGER DEFAULT 0,
          last_read_date TEXT,
          read_dates TEXT,
          isPinned INTEGER DEFAULT 0,
          notifications_enabled INTEGER DEFAULT 1,
          is_notification_only INTEGER DEFAULT 0
        )
      ''');
    } catch (e) {
      rethrow;
    }
  }

  // Fallback method for individual column upgrades if batch fails
  Future<void> _handleIndividualUpgrades(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {

    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE custom_duas ADD COLUMN last_read TEXT');
      } catch (e) {
        // Could not add last_read column
      }
    }

    if (oldVersion < 3) {
      try {
        await db.execute(
          'ALTER TABLE custom_duas ADD COLUMN reminder_days TEXT',
        );
      } catch (e) {
        // Could not add reminder_days column
      }

      try {
        await db.execute(
          'ALTER TABLE custom_duas ADD COLUMN reminder_time TEXT',
        );
      } catch (e) {
        // Could not add reminder_time column
      }

      try {
        await db.execute(
          'ALTER TABLE custom_duas ADD COLUMN read_count INTEGER DEFAULT 0',
        );
      } catch (e) {
        // Could not add read_count column
      }

      try {
        await db.execute(
          'ALTER TABLE custom_duas ADD COLUMN last_read_date TEXT',
        );
      } catch (e) {
        // Could not add last_read_date column
      }

      try {
        await db.execute('ALTER TABLE custom_duas ADD COLUMN read_dates TEXT');
      } catch (e) {
        // Could not add read_dates column
      }
    }
  }

  Future<int> insertDua(Map<String, dynamic> dua) async {
    final db = await instance.database;

    // Add current timestamp
    dua['created_at'] = DateTime.now().toIso8601String();

    return await db.insert('custom_duas', dua);
  }

  // دالة للحصول على جميع الأدعية (للاستخدام الداخلي والإشعارات)
  Future<List<Map<String, dynamic>>> getAllDuasByPerson(String personName) async {
    try {
      final db = await instance.database;
      final result = await db.query(
        'custom_duas',
        where: 'person_name = ?',
        whereArgs: [personName],
        orderBy: 'created_at DESC',
      );
      return result;
    } catch (e) {
      return [];
    }
  }

  // دالة للحصول على الأدعية المرئية فقط (استبعاد أدعية الإشعارات الخفية)
  Future<List<Map<String, dynamic>>> getDuasByPerson(String personName) async {
    try {
      final db = await instance.database;
      final result = await db.query(
        'custom_duas',
        where: 'person_name = ? AND (is_notification_only IS NULL OR is_notification_only = 0)',
        whereArgs: [personName],
        orderBy: 'created_at DESC',
      );

      // Ensure all duas have required fields with default values
      final processedResult = result.map((dua) {
        final processedDua = Map<String, dynamic>.from(dua);
        processedDua['isPinned'] ??= 0;
        processedDua['read_count'] ??= 0;
        processedDua['created_at'] ??= DateTime.now().toIso8601String();
        processedDua['notifications_enabled'] ??= 1; // افتراضياً مفعلة
        processedDua['is_notification_only'] ??= 0; // افتراضياً مرئي
        return processedDua;
      }).toList();


      return processedResult;
    } catch (e) {
      // Return empty list instead of throwing to prevent app crash
      return [];
    }
  }

  Future<int> deleteDua(int id) async {
    try {
      // إلغاء الإشعارات للدعاء قبل حذفه
      await NotificationService.instance.cancelDuaNotifications(id);

      final db = await instance.database;
      final result = await db.delete(
        'custom_duas',
        where: 'id = ?',
        whereArgs: [id],
      );
      return result;
    } catch (e) {
      return 0;
    }
  }

  // Delete all duas for a specific person
  Future<int> deleteDuasByPerson(String personName) async {
    try {
      final db = await instance.database;

      // أولاً، احصل على جميع الأدعية للشخص لإلغاء إشعاراتها
      final duasToDelete = await db.query(
        'custom_duas',
        where: 'person_name = ?',
        whereArgs: [personName],
      );

      // إلغاء الإشعارات لكل دعاء
      for (final dua in duasToDelete) {
        final duaId = dua['id'] as int?;
        if (duaId != null) {
          await NotificationService.instance.cancelDuaNotifications(duaId);
        }
      }

      // ثم احذف الأدعية من قاعدة البيانات
      final result = await db.delete(
        'custom_duas',
        where: 'person_name = ?',
        whereArgs: [personName],
      );
      return result;
    } catch (e) {
      return 0;
    }
  }

  // Get all persons with their total read_count across their duas, ordered descending
  Future<List<Map<String, dynamic>>> getAllPersonsByTotalReads() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery(
        'SELECT person_name, SUM(read_count) as total_reads '
        'FROM custom_duas '
        'WHERE person_name IS NOT NULL AND person_name != "" '
        'GROUP BY person_name '
        'ORDER BY total_reads DESC',
      );
      return result;
    } catch (e) {
      return [];
    }
  }

  // Get the person with the highest total read_count across their duas
  Future<Map<String, dynamic>?> getTopPersonByTotalReads() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery(
        'SELECT person_name, SUM(read_count) as total_reads '
        'FROM custom_duas '
        'WHERE person_name IS NOT NULL AND person_name != "" '
        'GROUP BY person_name '
        'ORDER BY total_reads DESC '
        'LIMIT 1',
      );

      if (result.isEmpty) {
        return null;
      }

      final topPerson = result.first;
      return topPerson;
    } catch (e) {
      return null;
    }
  }

  // Get the top dua (by read_count) for a given person
  Future<Map<String, dynamic>?> getTopDuaForPerson(String personName) async {
    try {
      final db = await instance.database;
      final result = await db.query(
        'custom_duas',
        columns: ['content', 'read_count'],
        where: 'person_name = ?',
        whereArgs: [personName],
        orderBy: 'read_count DESC, created_at DESC',
        limit: 1,
      );
      if (result.isEmpty) return null;
      return result.first;
    } catch (e) {
      return null;
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}

// Singleton instance
final duaDatabase = DuaDatabase.instance;
