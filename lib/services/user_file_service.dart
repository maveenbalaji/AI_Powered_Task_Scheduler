import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import '../models/user_model.dart';
import '../models/task_model.dart';
import 'auth_service.dart';

class UserFileService {
  static const String _usersFolder = 'users';
  static const String _masterUsersFile = 'master_users.json';
  static const String _tasksKey = 'tasks';
  static const String _taskHistoryKey = 'task_history';
  static const String _activitiesKey = 'activities';

  /// Get the application documents directory for user data
  static Future<Directory> getAppDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    return Directory('${directory.path}/task_scheduler');
  }

  /// Get the master users file
  static Future<File> _getMasterUsersFile() async {
    final appDir = await getAppDirectory();
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }
    return File('${appDir.path}/$_masterUsersFile');
  }

  /// Get user-specific data file
  static Future<File> _getUserDataFile(int userId) async {
    final appDir = await getAppDirectory();
    final usersDir = Directory('${appDir.path}/$_usersFolder');

    if (!await usersDir.exists()) {
      await usersDir.create(recursive: true);
    }

    return File('${usersDir.path}/user_${userId}.json');
  }

  /// Load all users from master file
  static Future<Map<String, dynamic>> _loadMasterUsers() async {
    try {
      final masterFile = await _getMasterUsersFile();

      if (!await masterFile.exists()) {
        return {};
      }

      final content = await masterFile.readAsString();
      if (content.isEmpty) {
        return {};
      }

      return jsonDecode(content);
    } catch (e) {
      print('Error loading master users: $e');
      return {};
    }
  }

  /// Save all users to master file
  static Future<void> _saveMasterUsers(Map<String, dynamic> usersData) async {
    try {
      final masterFile = await _getMasterUsersFile();
      await masterFile.writeAsString(jsonEncode(usersData));
    } catch (e) {
      print('Error saving master users: $e');
      rethrow;
    }
  }

  /// Register a new user in the master file
  static Future<void> registerUser(UserModel user) async {
    try {
      final usersData = await _loadMasterUsers();

      // Add user to master data
      usersData[user.id.toString()] = {
        'id': user.id,
        'username': user.username,
        'firstName': user.firstName,
        'lastName': user.lastName,
        'email': user.email,
        'password': user.password,
        'createdAt': user.createdAt.toIso8601String(),
        'lastLoginAt': user.lastLoginAt.toIso8601String(),
      };

      await _saveMasterUsers(usersData);

      // Create empty user data file
      await _createEmptyUserDataFile(user.id!);
    } catch (e) {
      print('Error registering user: $e');
      rethrow;
    }
  }

  /// Create empty user data file
  static Future<void> _createEmptyUserDataFile(int userId) async {
    try {
      final userFile = await _getUserDataFile(userId);

      final userData = {_tasksKey: {}, _taskHistoryKey: [], _activitiesKey: []};

      await userFile.writeAsString(jsonEncode(userData));
    } catch (e) {
      print('Error creating empty user data file: $e');
      rethrow;
    }
  }

  /// Validate user credentials against master file
  static Future<UserModel?> validateUser(
    String usernameOrEmail,
    String password,
  ) async {
    try {
      final usersData = await _loadMasterUsers();

      // Find user by username or email
      UserModel? user;
      for (final entry in usersData.entries) {
        final userData = entry.value;
        if (userData is Map<String, dynamic>) {
          if ((userData['username'] == usernameOrEmail ||
                  userData['email'] == usernameOrEmail) &&
              userData['password'] == password) {
            user = UserModel(
              id: userData['id'],
              username: userData['username'],
              email: userData['email'],
              password: userData['password'],
              firstName: userData['firstName'],
              lastName: userData['lastName'],
              createdAt: DateTime.parse(userData['createdAt']),
              lastLoginAt: DateTime.parse(userData['lastLoginAt']),
            );
            break;
          }
        }
      }

      return user;
    } catch (e) {
      print('Error validating user: $e');
      return null;
    }
  }

  /// Update user's last login time
  static Future<void> updateUserLastLogin(int userId) async {
    try {
      final usersData = await _loadMasterUsers();
      final userData = usersData[userId.toString()];

      if (userData != null && userData is Map<String, dynamic>) {
        userData['lastLoginAt'] = DateTime.now().toIso8601String();
        await _saveMasterUsers(usersData);
      }
    } catch (e) {
      print('Error updating user last login: $e');
    }
  }

  /// Save tasks for a user
  static Future<void> saveUserTasks(
    int userId,
    Map<String, List<TaskModel>> tasks,
  ) async {
    try {
      final userData = await _loadUserData(userId);

      // Convert tasks to JSON format
      final tasksJson = <String, dynamic>{};
      tasks.forEach((date, taskList) {
        tasksJson[date] = taskList.map((task) => task.toJson()).toList();
      });

      userData[_tasksKey] = tasksJson;
      await _saveUserData(userId, userData);
    } catch (e) {
      print('Error saving user tasks: $e');
      rethrow;
    }
  }

  /// Load tasks for a user
  static Future<Map<String, List<TaskModel>>> loadUserTasks(int userId) async {
    try {
      final userData = await _loadUserData(userId);
      final tasksData = userData[_tasksKey];

      if (tasksData == null || tasksData is! Map<String, dynamic>) {
        return {};
      }

      final Map<String, List<TaskModel>> tasks = {};
      tasksData.forEach((date, taskList) {
        if (taskList is List) {
          tasks[date] = taskList
              .map(
                (taskJson) =>
                    TaskModel.fromJson(taskJson as Map<String, dynamic>),
              )
              .toList();
        }
      });

      return tasks;
    } catch (e) {
      print('Error loading user tasks: $e');
      return {};
    }
  }

  /// Save a single task for a user on a specific date
  static Future<void> saveTaskForDate(
    int userId,
    DateTime date,
    TaskModel task,
  ) async {
    try {
      final userData = await _loadUserData(userId);
      final tasksData = userData[_tasksKey] as Map<String, dynamic>? ?? {};

      final dateString = _formatDate(date);
      final dateTasks = tasksData[dateString] as List<dynamic>? ?? [];

      // Check if task already exists (by id)
      bool taskExists = false;
      for (int i = 0; i < dateTasks.length; i++) {
        if (dateTasks[i] is Map<String, dynamic> &&
            dateTasks[i]['id'] == task.id) {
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

      tasksData[dateString] = dateTasks;
      userData[_tasksKey] = tasksData;

      await _saveUserData(userId, userData);
    } catch (e) {
      print('Error saving task for date: $e');
      rethrow;
    }
  }

  /// Load tasks for a user on a specific date
  static Future<List<TaskModel>> loadTasksForDate(
    int userId,
    DateTime date,
  ) async {
    try {
      final userData = await _loadUserData(userId);
      final tasksData = userData[_tasksKey] as Map<String, dynamic>? ?? {};

      final dateString = _formatDate(date);
      final dateTasks = tasksData[dateString] as List<dynamic>? ?? [];

      return dateTasks
          .map(
            (taskJson) => TaskModel.fromJson(taskJson as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      print('Error loading tasks for date: $e');
      return [];
    }
  }

  /// Delete a task for a user on a specific date
  static Future<void> deleteTaskForDate(
    int userId,
    DateTime date,
    int taskId,
  ) async {
    try {
      final userData = await _loadUserData(userId);
      final tasksData = userData[_tasksKey] as Map<String, dynamic>? ?? {};

      final dateString = _formatDate(date);
      final dateTasks = tasksData[dateString] as List<dynamic>? ?? [];

      // Remove task with matching ID
      dateTasks.removeWhere(
        (task) => task is Map<String, dynamic> && task['id'] == taskId,
      );

      tasksData[dateString] = dateTasks;
      userData[_tasksKey] = tasksData;

      await _saveUserData(userId, userData);
    } catch (e) {
      print('Error deleting task for date: $e');
      rethrow;
    }
  }

  /// Update task status for a user
  static Future<void> updateTaskStatus(
    int userId,
    int taskId,
    String status,
  ) async {
    try {
      final userData = await _loadUserData(userId);
      final tasksData = userData[_tasksKey] as Map<String, dynamic>? ?? {};

      bool taskFound = false;

      // Iterate through all dates to find the task
      tasksData.forEach((date, dateTasks) {
        if (dateTasks is List && !taskFound) {
          for (int i = 0; i < dateTasks.length; i++) {
            if (dateTasks[i] is Map<String, dynamic> &&
                dateTasks[i]['id'] == taskId) {
              // Update the task status
              final taskJson = Map<String, dynamic>.from(
                dateTasks[i] as Map<String, dynamic>,
              );
              taskJson['isCompleted'] = (status == 'completed');
              dateTasks[i] = taskJson;
              taskFound = true;
              break;
            }
          }
        }
      });

      if (taskFound) {
        userData[_tasksKey] = tasksData;
        await _saveUserData(userId, userData);
      }
    } catch (e) {
      print('Error updating task status: $e');
      rethrow;
    }
  }

  /// Add task to history for a user
  static Future<void> addTaskToHistory(int userId, TaskModel task) async {
    try {
      final userData = await _loadUserData(userId);
      final history = userData[_taskHistoryKey] as List<dynamic>? ?? [];

      // Add task to history
      history.add(task.toJson());

      // Keep only the last 100 history items
      if (history.length > 100) {
        history.removeRange(0, history.length - 100);
      }

      userData[_taskHistoryKey] = history;
      await _saveUserData(userId, userData);
    } catch (e) {
      print('Error adding task to history: $e');
      rethrow;
    }
  }

  /// Load task history for a user
  static Future<List<TaskModel>> loadTaskHistory(int userId) async {
    try {
      final userData = await _loadUserData(userId);
      final historyData = userData[_taskHistoryKey] as List<dynamic>? ?? [];

      return historyData
          .map(
            (taskJson) => TaskModel.fromJson(taskJson as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      print('Error loading task history: $e');
      return [];
    }
  }

  /// Log user activity
  static Future<void> logUserActivity(
    int userId,
    String activity, {
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final userData = await _loadUserData(userId);
      final activities = userData[_activitiesKey] as List<dynamic>? ?? [];

      final activityEntry = {
        'timestamp': DateTime.now().toIso8601String(),
        'activity': activity,
        'additionalData': additionalData,
      };

      // Add activity to list
      activities.add(activityEntry);

      // Keep only the last 200 activities
      if (activities.length > 200) {
        activities.removeRange(0, activities.length - 200);
      }

      userData[_activitiesKey] = activities;
      await _saveUserData(userId, userData);
    } catch (e) {
      print('Error logging user activity: $e');
    }
  }

  /// Load user activities
  static Future<List<Map<String, dynamic>>> loadUserActivities(
    int userId,
  ) async {
    try {
      final userData = await _loadUserData(userId);
      final activitiesData = userData[_activitiesKey] as List<dynamic>? ?? [];

      return List<Map<String, dynamic>>.from(activitiesData);
    } catch (e) {
      print('Error loading user activities: $e');
      return [];
    }
  }

  /// Load user data from file
  static Future<Map<String, dynamic>> _loadUserData(int userId) async {
    try {
      final userFile = await _getUserDataFile(userId);

      if (!await userFile.exists()) {
        // Create empty user data file if it doesn't exist
        await _createEmptyUserDataFile(userId);
        return {_tasksKey: {}, _taskHistoryKey: [], _activitiesKey: []};
      }

      final content = await userFile.readAsString();
      if (content.isEmpty) {
        return {_tasksKey: {}, _taskHistoryKey: [], _activitiesKey: []};
      }

      return jsonDecode(content);
    } catch (e) {
      print('Error loading user data: $e');
      return {_tasksKey: {}, _taskHistoryKey: [], _activitiesKey: []};
    }
  }

  /// Save user data to file
  static Future<void> _saveUserData(
    int userId,
    Map<String, dynamic> userData,
  ) async {
    try {
      final userFile = await _getUserDataFile(userId);
      await userFile.writeAsString(jsonEncode(userData));
    } catch (e) {
      print('Error saving user data: $e');
      rethrow;
    }
  }

  /// Delete user data (both from master file and user file)
  static Future<void> deleteUserData(int userId) async {
    try {
      // Remove user from master file
      final usersData = await _loadMasterUsers();
      usersData.remove(userId.toString());
      await _saveMasterUsers(usersData);

      // Delete user's individual file
      final userFile = await _getUserDataFile(userId);
      if (await userFile.exists()) {
        await userFile.delete();
      }
    } catch (e) {
      print('Error deleting user data: $e');
      rethrow;
    }
  }

  /// Format date as yyyy-MM-dd string
  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
