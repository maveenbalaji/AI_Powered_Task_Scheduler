# File-Based User Data System

## Overview

This document explains the implementation of the file-based user data system in the V TASK SCHEDULER application. The system stores authentication details in a central file and creates individual files for each user's personal data.

## System Architecture

### Master Users File
- **File**: `master_users.json`
- **Location**: Application documents directory
- **Purpose**: Stores authentication information for all users
- **Data Structure**:
  ```json
  {
    "1": {
      "id": 1,
      "username": "userA",
      "firstName": "John",
      "lastName": "Doe",
      "email": "john@example.com",
      "password": "hashed_password",
      "createdAt": "2023-01-01T00:00:00.000Z",
      "lastLoginAt": "2023-01-01T00:00:00.000Z"
    }
  }
  ```

### Individual User Files
- **Pattern**: `user_{userId}.json`
- **Location**: `users/` subdirectory
- **Purpose**: Stores personal data for each user
- **Data Structure**:
  ```json
  {
    "tasks": {
      "2023-01-01": [
        {
          "id": 1,
          "time": "09:00 AM",
          "task": "Morning exercise",
          "details": "30 minutes of cardio",
          "durationMinutes": 30,
          "category": "exercise",
          "scheduledTime": "2023-01-01T09:00:00.000Z",
          "isCompleted": false,
          "notificationScheduled": false,
          "links": [],
          "priority": "basic"
        }
      ]
    },
    "task_history": [],
    "activities": [
      {
        "timestamp": "2023-01-01T00:00:00.000Z",
        "activity": "User logged in",
        "additionalData": null
      }
    ]
  }
  ```

## Implementation Details

### UserFileService

The `UserFileService` class handles all file-based operations:

1. **Registration**: Creates entries in `master_users.json` and initializes user data files
2. **Authentication**: Validates credentials against `master_users.json`
3. **Data Operations**: Manages tasks, history, and activities in individual user files
4. **Data Deletion**: Removes user entries from both master and individual files

### Integration with Existing Services

The file-based system integrates with existing services:

1. **AuthService**: Uses `UserFileService` for registration and login
2. **FileService**: Delegates to `UserFileService` when users are logged in
3. **UserActivityService**: Logs activities to individual user files

## Usage Examples

### Registering a New User
```dart
final user = UserModel(
  id: 1,
  username: 'newuser',
  email: 'newuser@example.com',
  password: 'hashed_password',
  firstName: 'New',
  lastName: 'User',
  createdAt: DateTime.now(),
  lastLoginAt: DateTime.now(),
);

await UserFileService.registerUser(user);
```

### Validating User Credentials
```dart
final user = await UserFileService.validateUser('username_or_email', 'hashed_password');
if (user != null) {
  // User authenticated successfully
}
```

### Saving User Tasks
```dart
final task = TaskModel(/* task data */);
await UserFileService.saveTaskForDate(userId, DateTime.now(), task);
```

### Loading User Tasks
```dart
final tasks = await UserFileService.loadTasksForDate(userId, DateTime.now());
```

## Benefits

1. **Data Isolation**: Each user's data is stored separately
2. **Scalability**: Easy to add new users without affecting existing data
3. **Performance**: Only loads data for the current user
4. **Security**: Authentication details are centralized while personal data is isolated
5. **Backup**: Individual user files can be easily backed up or exported

## File Locations

- **Master File**: `{app_documents}/task_scheduler/master_users.json`
- **User Files**: `{app_documents}/task_scheduler/users/user_{userId}.json`

## Error Handling

The system includes comprehensive error handling:
- File I/O errors are caught and logged
- Missing files are created automatically
- Data corruption is minimized through atomic writes
- Graceful fallbacks for edge cases

## Testing

Unit tests are included in `test/user_file_service_test.dart` to verify:
- User registration and file creation
- Credential validation
- Task saving and loading
- Data deletion