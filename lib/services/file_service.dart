import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import '../models/task_model.dart';
import 'auth_service.dart';
import 'user_file_service.dart';

class FileService {
  static const String _taskDataFolder = 'task_data';

  /// Get the application documents directory for task data
  static Future<Directory> _getAppDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    return Directory('${directory.path}/task_scheduler');
  }

  /// Get user-specific task data file
  static Future<File> _getUserTaskFile(int userId) async {
    final appDir = await _getAppDirectory();
    final taskDir = Directory('${appDir.path}/$_taskDataFolder');

    if (!await taskDir.exists()) {
      await taskDir.create(recursive: true);
    }

    return File('${taskDir.path}/user_${userId}_tasks.json');
  }

  /// Save a task for a specific date
  /// This method loads existing tasks, adds the new task, and saves back to file
  static Future<void> saveTaskForDate(
    int userId,
    DateTime date,
    TaskModel task,
  ) async {
    try {
      // If user is logged in, use the new file-based system
      if (AuthService.isLoggedIn) {
        await UserFileService.saveTaskForDate(userId, date, task);
        return;
      }

      // Fall back to old system for backward compatibility
      final taskFile = await _getUserTaskFile(userId);
      final dateString = _formatDate(date);

      // Load existing data
      Map<String, dynamic> userData = {};
      if (await taskFile.exists()) {
        try {
          final content = await taskFile.readAsString();
          if (content.isNotEmpty) {
            userData = jsonDecode(content);
          }
        } catch (e) {
          print('Error reading user task data: $e');
          // If there's an error reading, start with empty data
          userData = {};
        }
      }

      // Get existing tasks for this date or create empty list
      List<dynamic> dateTasks = userData[dateString] ?? [];

      // Check if task already exists (by taskId)
      bool taskExists = false;
      for (int i = 0; i < dateTasks.length; i++) {
        if (dateTasks[i]['id'] == task.id) {
          // Update existing task
          dateTasks[i] = task.toJson();
          taskExists = true;
          break;
        }
      }

      // If task doesn't exist, add it
      if (!taskExists) {
        dateTasks.add(task.toJson());
      }

      // Update the date entry
      userData[dateString] = dateTasks;

      // Write back to file atomically
      await _writeJsonAtomically(taskFile, userData);
    } catch (e) {
      print('Error saving task for date: $e');
      rethrow;
    }
  }

  /// Load tasks for a specific date
  static Future<List<TaskModel>> loadTasksForDate(
    int userId,
    DateTime date,
  ) async {
    try {
      // If user is logged in, use the new file-based system
      if (AuthService.isLoggedIn) {
        return await UserFileService.loadTasksForDate(userId, date);
      }

      // Fall back to old system for backward compatibility
      final taskFile = await _getUserTaskFile(userId);
      final dateString = _formatDate(date);

      if (!await taskFile.exists()) {
        return [];
      }

      final content = await taskFile.readAsString();
      if (content.isEmpty) {
        return [];
      }

      final userData = jsonDecode(content);
      final dateTasks = userData[dateString] ?? [];

      return List<TaskModel>.from(
        dateTasks.map(
          (taskJson) => TaskModel.fromJson(taskJson as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      print('Error loading tasks for date: $e');
      return [];
    }
  }

  /// Delete a task for a specific date
  static Future<void> deleteTaskForDate(
    int userId,
    DateTime date,
    int taskId,
  ) async {
    try {
      // If user is logged in, use the new file-based system
      if (AuthService.isLoggedIn) {
        await UserFileService.deleteTaskForDate(userId, date, taskId);
        return;
      }

      // Fall back to old system for backward compatibility
      final taskFile = await _getUserTaskFile(userId);
      final dateString = _formatDate(date);

      if (!await taskFile.exists()) {
        return;
      }

      final content = await taskFile.readAsString();
      if (content.isEmpty) {
        return;
      }

      final userData = jsonDecode(content);
      List<dynamic> dateTasks = userData[dateString] ?? [];

      // Remove task with matching ID
      dateTasks.removeWhere(
        (task) => task is Map<String, dynamic> && task['id'] == taskId,
      );

      // Update the date entry
      userData[dateString] = dateTasks;

      // Write back to file atomically
      await _writeJsonAtomically(taskFile, userData);
    } catch (e) {
      print('Error deleting task for date: $e');
      rethrow;
    }
  }

  /// Update a task for a specific date
  static Future<void> updateTaskForDate(
    int userId,
    DateTime date,
    TaskModel task,
  ) async {
    if (task.id == null) {
      throw Exception('Task must have an ID to be updated');
    }
    await saveTaskForDate(userId, date, task);
  }

  /// Update the status of a task
  static Future<void> updateTaskStatus(
    int userId,
    int taskId,
    String status,
  ) async {
    try {
      // If user is logged in, use the new file-based system
      if (AuthService.isLoggedIn) {
        await UserFileService.updateTaskStatus(userId, taskId, status);
        return;
      }

      // Fall back to old system for backward compatibility
      final taskFile = await _getUserTaskFile(userId);

      if (!await taskFile.exists()) {
        return;
      }

      final content = await taskFile.readAsString();
      if (content.isEmpty) {
        return;
      }

      final userData = jsonDecode(content);
      bool taskFound = false;

      // Iterate through all dates to find the task
      userData.forEach((date, tasks) {
        if (tasks is List && !taskFound) {
          for (int i = 0; i < tasks.length; i++) {
            if (tasks[i] is Map<String, dynamic> && tasks[i]['id'] == taskId) {
              // Update the task status
              final taskJson = Map<String, dynamic>.from(
                tasks[i] as Map<String, dynamic>,
              );
              taskJson['isCompleted'] = (status == 'completed');
              tasks[i] = taskJson;
              taskFound = true;
              break;
            }
          }
        }
      });

      if (taskFound) {
        // Write back to file atomically
        await _writeJsonAtomically(taskFile, userData);
      }
    } catch (e) {
      print('Error updating task status: $e');
      rethrow;
    }
  }

  /// Get all tasks for a user across all dates
  static Future<Map<String, List<TaskModel>>> getAllUserTasks(
    int userId,
  ) async {
    try {
      // If user is logged in, use the new file-based system
      if (AuthService.isLoggedIn) {
        return await UserFileService.loadUserTasks(userId);
      }

      // Fall back to old system for backward compatibility
      final taskFile = await _getUserTaskFile(userId);

      if (!await taskFile.exists()) {
        return {};
      }

      final content = await taskFile.readAsString();
      if (content.isEmpty) {
        return {};
      }

      final userData = jsonDecode(content);
      final Map<String, List<TaskModel>> result = {};

      userData.forEach((date, tasks) {
        if (tasks is List) {
          result[date] = List<TaskModel>.from(
            tasks.map(
              (taskJson) =>
                  TaskModel.fromJson(taskJson as Map<String, dynamic>),
            ),
          );
        }
      });

      return result;
    } catch (e) {
      print('Error loading all user tasks: $e');
      return {};
    }
  }

  /// Format date as yyyy-MM-dd string
  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Write JSON data to file atomically to prevent data corruption
  static Future<void> _writeJsonAtomically(File file, dynamic data) async {
    final tempFile = File('${file.path}.tmp');
    await tempFile.writeAsString(jsonEncode(data));
    await tempFile.rename(file.path);
  }
}
