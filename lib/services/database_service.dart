import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'dart:convert';
import '../models/task_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'user_activity_service.dart';

class DatabaseService {
  static Database? _database;
  static const String _tableName = 'tasks';

  static Future<void> initialize() async {
    // Initialize FFI for desktop platforms
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'task_scheduler.db');

    _database = await openDatabase(
      path,
      version: 5, // Increment version for new priority column
      onCreate: (db, version) async {
        // Create tasks table
        await db.execute('''
          CREATE TABLE $_tableName(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            time TEXT NOT NULL,
            task TEXT NOT NULL,
            details TEXT NOT NULL,
            durationMinutes INTEGER NOT NULL,
            category TEXT NOT NULL,
            scheduledTime TEXT NOT NULL,
            isCompleted INTEGER NOT NULL DEFAULT 0,
            notificationScheduled INTEGER NOT NULL DEFAULT 0,
            links TEXT NOT NULL DEFAULT '[]',
            userId INTEGER,
            priority TEXT NOT NULL DEFAULT 'basic'
          )
        ''');

        // Create users table
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            email TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            first_name TEXT NOT NULL,
            last_name TEXT NOT NULL,
            profile_image_url TEXT,
            created_at TEXT NOT NULL,
            last_login_at TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE $_tableName ADD COLUMN links TEXT NOT NULL DEFAULT "[]"',
          );
        }
        if (oldVersion < 3) {
          // Add userId column to tasks table
          await db.execute('ALTER TABLE $_tableName ADD COLUMN userId INTEGER');

          // Create users table
          await db.execute('''
            CREATE TABLE users(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              username TEXT UNIQUE NOT NULL,
              email TEXT UNIQUE NOT NULL,
              password TEXT NOT NULL,
              first_name TEXT NOT NULL,
              last_name TEXT NOT NULL,
              profile_image_url TEXT,
              created_at TEXT NOT NULL,
              last_login_at TEXT
            )
          ''');
        }
        if (oldVersion < 4) {
          // Drop and recreate users table with correct column names
          await db.execute('DROP TABLE IF EXISTS users');
          await db.execute('''
            CREATE TABLE users(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              username TEXT UNIQUE NOT NULL,
              email TEXT UNIQUE NOT NULL,
              password TEXT NOT NULL,
              first_name TEXT NOT NULL,
              last_name TEXT NOT NULL,
              profile_image_url TEXT,
              created_at TEXT NOT NULL,
              last_login_at TEXT
            )
          ''');
        }
        if (oldVersion < 5) {
          // Add priority column to tasks table
          await db.execute(
            'ALTER TABLE $_tableName ADD COLUMN priority TEXT NOT NULL DEFAULT "basic"',
          );
        }
      },
    );

    // Initialize AuthService
    await AuthService.initialize(_database!);
  }

  static Database get database {
    if (_database == null) {
      throw Exception('Database not initialized. Call initialize() first.');
    }
    return _database!;
  }

  static Future<int> insertTask(TaskModel task) async {
    final db = database;
    final taskMap = task.toJson();
    taskMap['isCompleted'] = task.isCompleted ? 1 : 0;
    taskMap['notificationScheduled'] = task.notificationScheduled ? 1 : 0;
    // Convert links array to JSON string
    taskMap['links'] = jsonEncode(task.links);

    // Add priority field
    taskMap['priority'] = task.priority.toString().split('.').last;

    // Add current user ID if logged in
    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      taskMap['userId'] = AuthService.currentUser!.id;
    }

    final taskId = await db.insert(_tableName, taskMap);

    // Log task creation activity
    await UserActivityService.logTaskCreation(1);

    return taskId;
  }

  static Future<List<TaskModel>> getAllTasks() async {
    final db = database;

    List<Map<String, dynamic>> maps;
    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      // Get tasks for current user only
      maps = await db.query(
        _tableName,
        where: 'userId = ?',
        whereArgs: [AuthService.currentUser!.id],
      );
    } else {
      // If no user logged in, get all tasks (backward compatibility)
      maps = await db.query(_tableName);
    }

    return List.generate(maps.length, (i) {
      final map = Map<String, dynamic>.from(maps[i]);
      map['isCompleted'] = maps[i]['isCompleted'] == 1;
      map['notificationScheduled'] = maps[i]['notificationScheduled'] == 1;
      // Convert links JSON string back to List<String>
      if (maps[i]['links'] != null) {
        map['links'] = List<String>.from(jsonDecode(maps[i]['links']));
      } else {
        map['links'] = <String>[];
      }

      // Handle priority field - convert to String as expected by TaskModel.fromJson
      if (maps[i]['priority'] != null) {
        // Store the priority as a String directly, not as TaskPriority enum
        map['priority'] = maps[i]['priority'];
      } else {
        // Default to basic as String
        map['priority'] = 'basic';
      }

      return TaskModel.fromJson(map);
    });
  }

  static Future<List<TaskModel>> getTodayTasks() async {
    final db = database;
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    List<Map<String, dynamic>> maps;
    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      // Get today's tasks for current user only
      maps = await db.query(
        _tableName,
        where: 'scheduledTime >= ? AND scheduledTime < ? AND userId = ?',
        whereArgs: [
          startOfDay.toIso8601String(),
          endOfDay.toIso8601String(),
          AuthService.currentUser!.id,
        ],
        orderBy: 'scheduledTime ASC',
      );
    } else {
      // If no user logged in, get all today's tasks (backward compatibility)
      maps = await db.query(
        _tableName,
        where: 'scheduledTime >= ? AND scheduledTime < ?',
        whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
        orderBy: 'scheduledTime ASC',
      );
    }

    return List.generate(maps.length, (i) {
      final map = Map<String, dynamic>.from(maps[i]);
      map['isCompleted'] = maps[i]['isCompleted'] == 1;
      map['notificationScheduled'] = maps[i]['notificationScheduled'] == 1;
      // Convert links JSON string back to List<String>
      if (maps[i]['links'] != null) {
        map['links'] = List<String>.from(jsonDecode(maps[i]['links']));
      } else {
        map['links'] = <String>[];
      }

      // Handle priority field - convert to String as expected by TaskModel.fromJson
      if (maps[i]['priority'] != null) {
        // Store the priority as a String directly, not as TaskPriority enum
        map['priority'] = maps[i]['priority'];
      } else {
        // Default to basic as String
        map['priority'] = 'basic';
      }

      return TaskModel.fromJson(map);
    });
  }

  // Add method to get tasks for a specific date
  static Future<List<TaskModel>> getTasksForDate(DateTime date) async {
    final db = database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    List<Map<String, dynamic>> maps;
    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      // Get tasks for current user only for the specified date
      maps = await db.query(
        _tableName,
        where: 'scheduledTime >= ? AND scheduledTime < ? AND userId = ?',
        whereArgs: [
          startOfDay.toIso8601String(),
          endOfDay.toIso8601String(),
          AuthService.currentUser!.id,
        ],
        orderBy: 'scheduledTime ASC',
      );
    } else {
      // If no user logged in, get all tasks for the date (backward compatibility)
      maps = await db.query(
        _tableName,
        where: 'scheduledTime >= ? AND scheduledTime < ?',
        whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
        orderBy: 'scheduledTime ASC',
      );
    }

    return List.generate(maps.length, (i) {
      final map = Map<String, dynamic>.from(maps[i]);
      map['isCompleted'] = maps[i]['isCompleted'] == 1;
      map['notificationScheduled'] = maps[i]['notificationScheduled'] == 1;
      // Convert links JSON string back to List<String>
      if (maps[i]['links'] != null) {
        map['links'] = List<String>.from(jsonDecode(maps[i]['links']));
      } else {
        map['links'] = <String>[];
      }

      // Handle priority field - convert to String as expected by TaskModel.fromJson
      if (maps[i]['priority'] != null) {
        // Store the priority as a String directly, not as TaskPriority enum
        map['priority'] = maps[i]['priority'];
      } else {
        // Default to basic as String
        map['priority'] = 'basic';
      }

      return TaskModel.fromJson(map);
    });
  }

  static Future<void> updateTask(TaskModel task) async {
    final db = database;
    final taskMap = task.toJson();
    taskMap['isCompleted'] = task.isCompleted ? 1 : 0;
    taskMap['notificationScheduled'] = task.notificationScheduled ? 1 : 0;
    // Convert links array to JSON string
    taskMap['links'] = jsonEncode(task.links);

    // Add priority field
    taskMap['priority'] = task.priority.toString().split('.').last;

    // Ensure user can only update their own tasks
    String whereClause = 'id = ?';
    List<dynamic> whereArgs = [task.id];

    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      whereClause = 'id = ? AND userId = ?';
      whereArgs = [task.id, AuthService.currentUser!.id];
    }

    await db.update(
      _tableName,
      taskMap,
      where: whereClause,
      whereArgs: whereArgs,
    );

    // Log task update activity
    await UserActivityService.logActivity(
      'Task updated',
      additionalData: {'task_id': task.id},
    );
  }

  static Future<void> deleteTask(int id) async {
    final db = database;

    // Ensure user can only delete their own tasks
    String whereClause = 'id = ?';
    List<dynamic> whereArgs = [id];

    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      whereClause = 'id = ? AND userId = ?';
      whereArgs = [id, AuthService.currentUser!.id];
    }

    await db.delete(_tableName, where: whereClause, whereArgs: whereArgs);

    // Log task deletion activity
    await UserActivityService.logTaskDeletion(id);
  }

  static Future<void> clearAllTasks() async {
    final db = database;

    // Clear only current user's tasks
    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      await db.delete(
        _tableName,
        where: 'userId = ?',
        whereArgs: [AuthService.currentUser!.id],
      );
    } else {
      // If no user logged in, clear all tasks (backward compatibility)
      await db.delete(_tableName);
    }
  }

  static Future<void> markTaskCompleted(int id) async {
    final db = database;

    // Ensure user can only mark their own tasks as completed
    String whereClause = 'id = ?';
    List<dynamic> whereArgs = [id];

    if (AuthService.isLoggedIn && AuthService.currentUser != null) {
      whereClause = 'id = ? AND userId = ?';
      whereArgs = [id, AuthService.currentUser!.id];
    }

    await db.update(
      _tableName,
      {'isCompleted': 1},
      where: whereClause,
      whereArgs: whereArgs,
    );

    // Log task completion activity
    await UserActivityService.logTaskCompletion(id);
  }

  // Add a method to reset the database - useful for schema changes
  static Future<void> resetDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }

    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'task_scheduler.db');

    // Delete the old database file
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }

    // Reinitialize with new schema
    await initialize();
  }

  // Delete all data for a specific user
  static Future<void> deleteAllUserData(int userId) async {
    final db = database;

    // Delete all tasks for the user
    await db.delete(_tableName, where: 'userId = ?', whereArgs: [userId]);

    // Log user data deletion activity
    await UserActivityService.logActivity(
      'All user data deleted',
      additionalData: {
        'userId': userId,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }
}
