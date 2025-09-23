import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:taks_scheduler/services/user_file_service.dart';
import 'package:taks_scheduler/models/user_model.dart';
import 'package:taks_scheduler/models/task_model.dart';

void main() {
  group('UserFileService Tests', () {
    late UserModel testUser;

    setUp(() async {
      // Create test user
      testUser = UserModel(
        id: 1,
        username: 'testuser',
        email: 'test@example.com',
        password: 'hashedpassword123',
        firstName: 'Test',
        lastName: 'User',
        createdAt: DateTime.now(),
        lastLoginAt: DateTime.now(),
      );
    });

    tearDown(() async {
      // Note: In a real test, we would clean up test files here
    });

    test('Register user creates user file', () async {
      // Register user
      await UserFileService.registerUser(testUser);

      // Check that user data file exists
      final appDir = await UserFileService.getAppDirectory();
      final userFile = File('${appDir.path}/users/user_1.json');
      expect(await userFile.exists(), true);

      // Check user file content
      final userContent = await userFile.readAsString();
      final userData = jsonDecode(userContent);
      expect(userData.containsKey('tasks'), true);
      expect(userData.containsKey('task_history'), true);
      expect(userData.containsKey('activities'), true);
    });

    test('Save and load tasks works correctly', () async {
      // Register user first
      await UserFileService.registerUser(testUser);

      // Create test task
      final testTask = TaskModel(
        id: 1,
        time: '09:00 AM',
        task: 'Test Task',
        details: 'Test task details',
        durationMinutes: 30,
        category: 'test',
        scheduledTime: DateTime.now(),
      );

      // Save task for date
      final testDate = DateTime(2023, 1, 1);
      await UserFileService.saveTaskForDate(testUser.id!, testDate, testTask);

      // Load tasks for date
      final tasks = await UserFileService.loadTasksForDate(
        testUser.id!,
        testDate,
      );
      expect(tasks.length, 1);
      expect(tasks[0].task, 'Test Task');
    });
  });
}
