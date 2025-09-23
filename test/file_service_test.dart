import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:taks_scheduler/services/file_service.dart';
import 'package:taks_scheduler/models/task_model.dart';

void main() {
  group('FileService Tests', () {
    const testUserId = 1;
    final testDate = DateTime(2023, 9, 16);
    final testTask = TaskModel(
      id: 1,
      time: '09:00 AM',
      task: 'Test Task',
      details: 'Test task details',
      durationMinutes: 30,
      category: 'test',
      scheduledTime: DateTime(2023, 9, 16, 9, 0),
    );

    setUp(() async {
      // Initialize binding for tests
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    tearDown(() async {
      // Clean up test files
      try {
        final directory = await getApplicationDocumentsDirectory();
        final taskDir = Directory('${directory.path}/task_scheduler/task_data');
        if (await taskDir.exists()) {
          await taskDir.delete(recursive: true);
        }

        // Also clean up user files
        final userDir = Directory('${directory.path}/task_scheduler/users');
        if (await userDir.exists()) {
          await userDir.delete(recursive: true);
        }

        // Clean up master users file
        final masterFile = File(
          '${directory.path}/task_scheduler/master_users.json',
        );
        if (await masterFile.exists()) {
          await masterFile.delete();
        }
      } catch (e) {
        // Ignore cleanup errors
      }
    });

    test('Save and load tasks for specific date', () async {
      // Save task for date
      await FileService.saveTaskForDate(testUserId, testDate, testTask);

      // Load tasks for date
      final tasks = await FileService.loadTasksForDate(testUserId, testDate);

      expect(tasks.length, 1);
      expect(tasks[0].task, 'Test Task');
      expect(tasks[0].id, 1);
    });

    test('Update task status', () async {
      // Save task first
      await FileService.saveTaskForDate(testUserId, testDate, testTask);

      // Update task status
      await FileService.updateTaskStatus(testUserId, 1, 'completed');

      // Load tasks and verify status
      final tasks = await FileService.loadTasksForDate(testUserId, testDate);

      expect(tasks.length, 1);
      expect(tasks[0].isCompleted, true);
    });

    test('Delete task for specific date', () async {
      // Save task first
      await FileService.saveTaskForDate(testUserId, testDate, testTask);

      // Delete task
      await FileService.deleteTaskForDate(testUserId, testDate, 1);

      // Load tasks and verify task is deleted
      final tasks = await FileService.loadTasksForDate(testUserId, testDate);

      expect(tasks.length, 0);
    });

    test('Tasks for different dates are preserved', () async {
      // Save task for first date
      await FileService.saveTaskForDate(testUserId, testDate, testTask);

      // Save task for second date
      final secondDate = DateTime(2023, 9, 17);
      final secondTask = TaskModel(
        id: 2,
        time: '10:00 AM',
        task: 'Second Task',
        details: 'Second task details',
        durationMinutes: 45,
        category: 'test',
        scheduledTime: DateTime(2023, 9, 17, 10, 0),
      );
      await FileService.saveTaskForDate(testUserId, secondDate, secondTask);

      // Load tasks for first date
      final firstDateTasks = await FileService.loadTasksForDate(
        testUserId,
        testDate,
      );
      expect(firstDateTasks.length, 1);
      expect(firstDateTasks[0].task, 'Test Task');

      // Load tasks for second date
      final secondDateTasks = await FileService.loadTasksForDate(
        testUserId,
        secondDate,
      );
      expect(secondDateTasks.length, 1);
      expect(secondDateTasks[0].task, 'Second Task');
    });
  });
}
