import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'user_file_service.dart';

class UserActivityService {
  static const String _activityLogFolder = 'user_activity_logs';
  static const String _userDataFolder = 'user_data';

  // Get the application documents directory
  static Future<Directory> _getAppDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    return Directory('${directory.path}/task_scheduler');
  }

  // Get user-specific activity log file
  static Future<File> _getUserActivityLogFile(int userId) async {
    final appDir = await _getAppDirectory();
    final activityDir = Directory('${appDir.path}/$_activityLogFolder');

    if (!await activityDir.exists()) {
      await activityDir.create(recursive: true);
    }

    return File('${activityDir.path}/user_${userId}_activity.txt');
  }

  // Get user-specific data file
  static Future<File> _getUserDataFile(int userId) async {
    final appDir = await _getAppDirectory();
    final dataDir = Directory('${appDir.path}/$_userDataFolder');

    if (!await dataDir.exists()) {
      await dataDir.create(recursive: true);
    }

    return File('${dataDir.path}/user_${userId}_data.txt');
  }

  // Log user activity
  static Future<void> logActivity(
    String activity, {
    Map<String, dynamic>? additionalData,
  }) async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return;
    }

    final user = AuthService.currentUser!;

    // Use the new file-based system for logged-in users
    if (AuthService.isLoggedIn) {
      await UserFileService.logUserActivity(
        user.id!,
        activity,
        additionalData: additionalData,
      );
      return;
    }

    // Fall back to old system for backward compatibility
    final activityFile = await _getUserActivityLogFile(user.id!);

    final timestamp = DateTime.now().toIso8601String();
    final logEntry = {
      'timestamp': timestamp,
      'user_id': user.id,
      'username': user.username,
      'activity': activity,
      'additional_data': additionalData,
    };

    final logLine = '${jsonEncode(logEntry)}\n';

    try {
      await activityFile.writeAsString(logLine, mode: FileMode.append);
      print('Activity logged: $activity for user ${user.username}');
    } catch (e) {
      print('Error logging activity: $e');
    }
  }

  // Save user-specific data
  static Future<void> saveUserData(String key, dynamic value) async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return;
    }

    final user = AuthService.currentUser!;

    // For the new system, we'll store this in the general user data
    // This is a simplified approach - in a real implementation, you might want a more structured approach
    await logActivity(
      'Data saved',
      additionalData: {'key': key, 'data_type': value.runtimeType.toString()},
    );
  }

  // Load user-specific data
  static Future<dynamic> loadUserData(
    String key, {
    dynamic defaultValue,
  }) async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return defaultValue;
    }

    // In the new system, we don't have a direct equivalent to this method
    // Activities are stored separately, so we return the default value
    return defaultValue;
  }

  // Get all user data
  static Future<Map<String, dynamic>> getAllUserData() async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return {};
    }

    // In the new system, user data is structured differently
    // We'll return an empty map for compatibility
    return {};
  }

  // Get user activity log
  static Future<List<Map<String, dynamic>>> getUserActivityLog({
    int? limit,
  }) async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return [];
    }

    final user = AuthService.currentUser!;

    // Use the new file-based system for logged-in users
    if (AuthService.isLoggedIn) {
      return await UserFileService.loadUserActivities(user.id!);
    }

    // Fall back to old system for backward compatibility
    final activityFile = await _getUserActivityLogFile(user.id!);

    if (!await activityFile.exists()) {
      return [];
    }

    try {
      final content = await activityFile.readAsString();
      if (content.isEmpty) {
        return [];
      }

      final lines = content.trim().split('\n');
      final activities = <Map<String, dynamic>>[];

      for (final line in lines.reversed) {
        if (line.isNotEmpty) {
          try {
            final activity = jsonDecode(line);
            activities.add(activity);

            if (limit != null && activities.length >= limit) {
              break;
            }
          } catch (e) {
            print('Error parsing activity line: $e');
          }
        }
      }

      return activities;
    } catch (e) {
      print('Error reading activity log: $e');
      return [];
    }
  }

  // Initialize user activity tracking
  static Future<void> initialize() async {
    await logActivity('App started');
  }

  // Log login activity
  static Future<void> logLogin() async {
    await logActivity('User logged in');
  }

  // Log logout activity
  static Future<void> logLogout() async {
    await logActivity('User logged out');
  }

  // Log task creation
  static Future<void> logTaskCreation(int taskCount) async {
    await logActivity(
      'Tasks created',
      additionalData: {'task_count': taskCount},
    );
  }

  // Log task completion
  static Future<void> logTaskCompletion(int taskId) async {
    await logActivity('Task completed', additionalData: {'task_id': taskId});
  }

  // Log task deletion
  static Future<void> logTaskDeletion(int taskId) async {
    await logActivity('Task deleted', additionalData: {'task_id': taskId});
  }

  // Log schedule generation
  static Future<void> logScheduleGeneration(
    String prompt,
    int taskCount,
  ) async {
    await logActivity(
      'Schedule generated',
      additionalData: {'prompt': prompt, 'generated_tasks': taskCount},
    );
  }

  // Clear user data (for logout or data reset)
  static Future<void> clearUserData() async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return;
    }

    final user = AuthService.currentUser!;
    await logActivity('User data cleared');

    try {
      final dataFile = await _getUserDataFile(user.id!);
      if (await dataFile.exists()) {
        await dataFile.delete();
      }
    } catch (e) {
      print('Error clearing user data: $e');
    }
  }

  // Get list of all users with activity logs
  static Future<List<String>> getAllUserLogs() async {
    final appDir = await _getAppDirectory();
    final activityDir = Directory('${appDir.path}/$_activityLogFolder');

    if (!await activityDir.exists()) {
      return [];
    }

    final files = await activityDir.list().toList();
    return files
        .where((file) => file is File && file.path.endsWith('.txt'))
        .map((file) => file.path.split('/').last)
        .toList();
  }

  // Export user data for backup
  static Future<String?> exportUserData() async {
    if (!AuthService.isLoggedIn || AuthService.currentUser == null) {
      return null;
    }

    // In the new system, we don't have a direct export method
    // We'll return null for compatibility
    return null;
  }
}
