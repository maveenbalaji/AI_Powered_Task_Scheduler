class TaskModel {
  final int? id;
  final String time;
  final String task;
  final String details;
  final int durationMinutes;
  final String category;
  final DateTime scheduledTime;
  final bool isCompleted;
  final bool notificationScheduled;
  final List<String> links;
  // Add priority field
  final TaskPriority priority;

  TaskModel({
    this.id,
    required this.time,
    required this.task,
    required this.details,
    required this.durationMinutes,
    required this.category,
    required this.scheduledTime,
    this.isCompleted = false,
    this.notificationScheduled = false,
    this.links = const [],
    this.priority = TaskPriority.basic, // Default priority
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'],
      time: json['time'],
      task: json['task'],
      details: json['details'],
      durationMinutes: json['durationMinutes'],
      category: json['category'],
      scheduledTime: DateTime.parse(json['scheduledTime']),
      isCompleted: json['isCompleted'] ?? false,
      notificationScheduled: json['notificationScheduled'] ?? false,
      links: json['links'] != null ? List<String>.from(json['links']) : [],
      priority: json['priority'] != null
          ? TaskPriority.values.firstWhere(
              (e) => e.toString() == 'TaskPriority.' + json['priority'],
              orElse: () => TaskPriority.basic,
            )
          : TaskPriority.basic,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'time': time,
      'task': task,
      'details': details,
      'durationMinutes': durationMinutes,
      'category': category,
      'scheduledTime': scheduledTime.toIso8601String(),
      'isCompleted': isCompleted,
      'notificationScheduled': notificationScheduled,
      'links': links,
      'priority': priority.toString().split('.').last, // Store enum as string
    };
  }

  TaskModel copyWith({
    int? id,
    String? time,
    String? task,
    String? details,
    int? durationMinutes,
    String? category,
    DateTime? scheduledTime,
    bool? isCompleted,
    bool? notificationScheduled,
    List<String>? links,
    TaskPriority? priority,
  }) {
    return TaskModel(
      id: id ?? this.id,
      time: time ?? this.time,
      task: task ?? this.task,
      details: details ?? this.details,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      category: category ?? this.category,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      isCompleted: isCompleted ?? this.isCompleted,
      notificationScheduled:
          notificationScheduled ?? this.notificationScheduled,
      links: links ?? this.links,
      priority: priority ?? this.priority,
    );
  }
}

// Add TaskPriority enum
enum TaskPriority {
  low, // Gray
  basic, // Green
  moderate, // Yellow
  high, // Red
}
