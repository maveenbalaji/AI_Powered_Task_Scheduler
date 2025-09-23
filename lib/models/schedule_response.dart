class ScheduleResponse {
  final List<ScheduleItem> schedule;

  ScheduleResponse({required this.schedule});

  factory ScheduleResponse.fromJson(Map<String, dynamic> json) {
    return ScheduleResponse(
      schedule: (json['schedule'] as List)
          .map((item) => ScheduleItem.fromJson(item))
          .toList(),
    );
  }
}

class ScheduleItem {
  final String time;
  final String task;
  final String details;
  final int durationMinutes;
  final String category;
  final List<String> links;

  ScheduleItem({
    required this.time,
    required this.task,
    required this.details,
    required this.durationMinutes,
    required this.category,
    this.links = const [],
  });

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      time: json['time'],
      task: json['task'],
      details: json['details'],
      durationMinutes: json['durationMinutes'],
      category: _validateCategory(json['category']),
      links: json['links'] != null ? List<String>.from(json['links']) : [],
    );
  }

  // Validate and fix categories to ensure only valid ones are used
  static String _validateCategory(String category) {
    const validCategories = [
      'Learning',
      'Break',
      'Meal',
      'Project',
      'Exercise',
      'Review',
      'Preparation',
    ];

    // Check if category is already valid
    if (validCategories.contains(category)) {
      return category;
    }

    // Map common invalid categories to valid ones
    final categoryMap = {
      'work': 'Project',
      'chore': 'Project',
      'wrap-up': 'Review',
      'wrapup': 'Review',
      'summary': 'Review',
      'reflection': 'Review',
      'planning': 'Preparation',
      'setup': 'Preparation',
      'prep': 'Preparation',
      'study': 'Learning',
      'practice': 'Learning',
      'implementation': 'Project',
      'coding': 'Project',
      'development': 'Project',
      'building': 'Project',
      'rest': 'Break',
      'relax': 'Break',
      'lunch': 'Meal',
      'dinner': 'Meal',
      'breakfast': 'Meal',
      'snack': 'Meal',
      'workout': 'Exercise',
      'fitness': 'Exercise',
      'training': 'Exercise',
    };

    final normalizedCategory = category.toLowerCase().trim();
    return categoryMap[normalizedCategory] ?? 'Learning'; // Default to Learning
  }

  Map<String, dynamic> toJson() {
    return {
      'time': time,
      'task': task,
      'details': details,
      'durationMinutes': durationMinutes,
      'category': category,
      'links': links,
    };
  }
}
