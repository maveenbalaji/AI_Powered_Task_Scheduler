import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:taks_scheduler/services/file_service.dart';
import 'package:taks_scheduler/models/task_model.dart';

void main() async {
  // Initialize Flutter binding
  TestWidgetsFlutterBinding.ensureInitialized();

  print('Testing task storage system...');

  const userId = 1;
  final date1 = DateTime(2023, 9, 16);
  final date2 = DateTime(2023, 9, 17);

  // Create test tasks
  final task1 = TaskModel(
    id: 1,
    time: '09:00 AM',
    task: 'Test Task 1',
    details: 'Test task 1 details',
    durationMinutes: 30,
    category: 'test',
    scheduledTime: DateTime(2023, 9, 16, 9, 0),
  );

  final task2 = TaskModel(
    id: 2,
    time: '10:00 AM',
    task: 'Test Task 2',
    details: 'Test task 2 details',
    durationMinutes: 45,
    category: 'test',
    scheduledTime: DateTime(2023, 9, 17, 10, 0),
  );

  try {
    print('Saving tasks...');

    // Save tasks for different dates
    await FileService.saveTaskForDate(userId, date1, task1);
    await FileService.saveTaskForDate(userId, date2, task2);

    print('Loading tasks for date 1...');
    final tasks1 = await FileService.loadTasksForDate(userId, date1);
    print('Tasks for date 1: ${tasks1.length} tasks loaded');
    if (tasks1.isNotEmpty) {
      print('  - Task: ${tasks1[0].task}');
    }

    print('Loading tasks for date 2...');
    final tasks2 = await FileService.loadTasksForDate(userId, date2);
    print('Tasks for date 2: ${tasks2.length} tasks loaded');
    if (tasks2.isNotEmpty) {
      print('  - Task: ${tasks2[0].task}');
    }

    print('Test completed successfully!');
  } catch (e) {
    print('Error during test: $e');
  }
}
