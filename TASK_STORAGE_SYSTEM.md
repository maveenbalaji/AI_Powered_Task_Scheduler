# Task Storage System

## Overview

This document explains the implementation of the task storage system in the V TASK SCHEDULER application. The system ensures that each user's tasks are saved persistently with complete history for each date.

## System Architecture

### File Structure

The system organizes task data in the following structure:

```
task_scheduler/
├── task_data/
│   ├── user_1_tasks.json
│   ├── user_2_tasks.json
│   └── ...
├── users/
│   ├── user_1.json
│   ├── user_2.json
│   └── ...
└── master_users.json
```

### File Purposes

1. **master_users.json**: Stores authentication information for all users
2. **task_data/user_{id}_tasks.json**: Legacy task storage (backward compatibility)
3. **users/user_{id}.json**: Primary storage for user tasks, history, and activities

## Implementation Details

### FileService Class

The `FileService` class provides the main interface for task storage operations:

```dart
class FileService {
  static Future<void> saveTaskForDate(int userId, DateTime date, TaskModel task)
  static Future<List<TaskModel>> loadTasksForDate(int userId, DateTime date)
  static Future<void> deleteTaskForDate(int userId, DateTime date, int taskId)
  static Future<void> updateTaskStatus(int userId, int taskId, String status)
}
```

### UserFileService Class

The `UserFileService` class handles the new file-based storage system:

```dart
class UserFileService {
  static Future<void> saveTaskForDate(int userId, DateTime date, TaskModel task)
  static Future<List<TaskModel>> loadTasksForDate(int userId, DateTime date)
  static Future<void> deleteTaskForDate(int userId, DateTime date, int taskId)
  static Future<void> updateTaskStatus(int userId, int taskId, String status)
}
```

## Data Format

### Task Storage Format

Tasks are stored in JSON format with the following structure:

```json
{
  "tasks": {
    "2023-09-16": [
      {
        "id": 1,
        "time": "09:00 AM",
        "task": "Morning exercise",
        "details": "30 minutes of cardio",
        "durationMinutes": 30,
        "category": "exercise",
        "scheduledTime": "2023-09-16T09:00:00.000Z",
        "isCompleted": false,
        "notificationScheduled": false,
        "links": [],
        "priority": "basic"
      }
    ],
    "2023-09-17": [
      {
        "id": 2,
        "time": "10:00 AM",
        "task": "Team meeting",
        "details": "Weekly team sync",
        "durationMinutes": 60,
        "category": "meeting",
        "scheduledTime": "2023-09-17T10:00:00.000Z",
        "isCompleted": false,
        "notificationScheduled": true,
        "links": ["https://meet.google.com/abc-defg-hij"],
        "priority": "high"
      }
    ]
  },
  "task_history": [],
  "activities": []
}
```

## Usage Examples

### Saving a Task

```dart
final task = TaskModel(
  id: 1,
  time: '09:00 AM',
  task: 'Morning exercise',
  details: '30 minutes of cardio',
  durationMinutes: 30,
  category: 'exercise',
  scheduledTime: DateTime(2023, 9, 16, 9, 0),
);

await FileService.saveTaskForDate(userId, DateTime(2023, 9, 16), task);
```

### Loading Tasks for a Date

```dart
final tasks = await FileService.loadTasksForDate(userId, DateTime(2023, 9, 16));
```

### Updating Task Status

```dart
await FileService.updateTaskStatus(userId, taskId, 'completed');
```

### Deleting a Task

```dart
await FileService.deleteTaskForDate(userId, DateTime(2023, 9, 16), taskId);
```

## Verification Steps

### Add Tasks for Multiple Dates

1. Add tasks for September 16
2. Add tasks for September 17
3. Verify tasks are saved correctly for each date

### Switch Between Dates

1. Switch to September 16 view
2. Verify tasks for September 16 are displayed
3. Switch to September 17 view
4. Verify tasks for September 17 are displayed

### Restart the App

1. Close the application
2. Restart the application
3. Verify tasks persist across app restarts

## Debugging Tips

### Check File Contents

Verify the contents of the JSON files in the user directories to ensure tasks are being saved correctly.

### Log Task Operations

Add print statements to log when tasks are added, saved, and loaded.

### Error Handling

All file operations are wrapped in try-catch blocks to handle errors gracefully.