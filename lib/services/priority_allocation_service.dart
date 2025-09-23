import 'dart:math';
import '../models/task_model.dart';
import '../services/database_service.dart';

class PriorityAllocationService {
  /// Automatically allocates tasks to days based on their priority levels
  /// High priority tasks are allocated to current or next day
  /// Moderate priority tasks are allocated within 3 days
  /// Basic priority tasks are allocated within a week
  /// Low priority tasks can be allocated up to 2 weeks in advance
  static DateTime calculateOptimalDate(TaskModel task, DateTime baseDate) {
    final now = DateTime.now();
    final random = Random();

    switch (task.priority) {
      case TaskPriority.high:
        // High priority: today or tomorrow
        return now.add(Duration(days: random.nextInt(2)));

      case TaskPriority.moderate:
        // Moderate priority: within 3 days
        return now.add(Duration(days: random.nextInt(3) + 1));

      case TaskPriority.basic:
        // Basic priority: within a week
        return now.add(Duration(days: random.nextInt(7) + 1));

      case TaskPriority.low:
      default:
        // Low priority: within 2 weeks
        return now.add(Duration(days: random.nextInt(14) + 1));
    }
  }

  /// Allocates a batch of tasks based on their priorities
  static Future<List<TaskModel>> allocateTasksByPriority(
    List<TaskModel> tasks,
  ) async {
    final allocatedTasks = <TaskModel>[];
    final now = DateTime.now();

    for (final task in tasks) {
      final optimalDate = calculateOptimalDate(task, now);
      final allocatedTask = task.copyWith(scheduledTime: optimalDate);
      allocatedTasks.add(allocatedTask);
    }

    return allocatedTasks;
  }

  /// Creates a priority-based schedule for a list of tasks
  static Future<void> createPriorityBasedSchedule(List<TaskModel> tasks) async {
    final allocatedTasks = await allocateTasksByPriority(tasks);

    // Save all allocated tasks to database
    for (final task in allocatedTasks) {
      await DatabaseService.insertTask(task);
    }
  }
}
