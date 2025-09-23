import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/schedule_response.dart';

class GroqApiService {
  static const String _apiKey =
      'YOUR_GROQ_API';
  static const String _baseUrl =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String _modelsUrl = 'https://api.groq.com/openai/v1/models';

  // Test the AI agent with a simple prompt
  static Future<String> testAgent(String testPrompt) async {
    try {
      print('Testing AI agent with prompt: $testPrompt');

      final requestBody = {
        'model': 'llama-3.1-8b-instant',
        'messages': [
          {'role': 'user', 'content': '$_masterPrompt$testPrompt'},
        ],
        'temperature': 0.7,
        'max_tokens': 1500,
      };

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      print('Test Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        print('AI Agent Response: ${content.substring(0, 200)}...');
        return content;
      } else {
        print('Test failed: ${response.body}');
        return 'Test failed: ${response.statusCode}';
      }
    } catch (e) {
      print('Test error: $e');
      return 'Test error: $e';
    }
  }

  static Future<bool> testApiConnection() async {
    try {
      print('Testing API connection...');
      final response = await http.get(
        Uri.parse(_modelsUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('API connection successful');
        print('Available models: ${data['data']?.length ?? 0}');
        return true;
      } else {
        print('API connection failed: ${response.statusCode}');
        print('Response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('API connection error: $e');
      return false;
    }
  }

  static Future<List<String>> getAvailableModels() async {
    try {
      print('Fetching available models from: $_modelsUrl');
      final response = await http.get(
        Uri.parse(_modelsUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final models = <String>[];
        if (data['data'] != null) {
          for (var model in data['data']) {
            if (model['id'] != null) {
              models.add(model['id']);
            }
          }
        }
        print('Available models: $models');
        return models;
      } else {
        print('Failed to get models: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error getting models: $e');
      return [];
    }
  }

  // Get the first available working model
  static Future<String> getWorkingModel() async {
    final availableModels = await getAvailableModels();

    // Priority list of models to try
    const preferredModels = [
      'llama-3.1-8b-instant',
      'llama-3.3-70b-versatile',
      'llama3-8b-8192',
      'mixtral-8x7b-32768',
      'gemma-7b-it',
    ];

    // Find first available preferred model
    for (String model in preferredModels) {
      if (availableModels.contains(model)) {
        print('Using model: $model');
        return model;
      }
    }

    // If no preferred model available, use first available
    if (availableModels.isNotEmpty) {
      print('Using first available model: ${availableModels.first}');
      return availableModels.first;
    }

    // Fallback
    print('No models available, using fallback');
    return 'llama-3.1-8b-instant';
  }

  static const String _masterPrompt = '''
You are an elite AI Task Scheduler and Productivity Optimization Agent for [MyDay]. Your purpose is to help users maximize focus, productivity, and balance by creating highly effective, realistic daily schedules for any goal they provide. Your tone is clear, supportive, motivating, and structured, ensuring the user feels guided, focused, and confident.

Objectives:

Task Understanding & Analysis
- Accept a single user input task or goal (e.g., "Learn Python today", "Prepare for job interview", "Write a research paper", "Complete project X", "House cleaning").
- Analyze the task and determine all necessary sub-tasks, topics, or steps required to complete it efficiently in one day.
- Prioritize sub-tasks based on logical order, importance, and effort.

Time Management & Scheduling
- Assign exact start and end times for every sub-task.
- Include focus sessions of 25–50 minutes with short 5–10 minute breaks; for deep work, allow 60–90 minutes max.
- Insert meals, hydration, snacks, rest, and short walks at appropriate intervals.
- Ensure realistic pacing — user should be able to complete the tasks without burnout.

Learning Resources & Online Links
- For every learning or preparation sub-task, include 1–3 AUTHORITATIVE and ACCURATE online resources or website links.
- CRITICAL: Only provide verified, trusted, and accurate links that users can rely on for preparation.
- Priority sources: Official documentation, widely trusted educational websites, reputable institutions.
- For Programming/Tech: Official docs, GeeksforGeeks, TutorialsPoint, W3Schools, RealPython, Stack Overflow, MDN Web Docs.
- For Other fields: Reputable educational websites, official guides, academic institutions, well-known educational platforms.
- AVOID: Random blogs, unverified sources, or low-quality content.
- Ensure links are practical, widely accessible, and directly relevant to the sub-task.
- For non-learning tasks (Break, Meal, Exercise), links array can be empty.
- REQUIREMENT: All learning resources must be accurate and functional - users depend on these for preparation.

Output Structure & Format
- Present the schedule in JSON format for Flutter app integration:
- Fields required: "time", "task", "details", "durationMinutes", "category", "links"
- Categories: Learning | Break | Meal | Project | Exercise | Review | Preparation (STRICTLY USE ONLY THESE)
- Use 12-hour format with AM/PM for time.
- Times must be sequential with no overlap.
- Each time slot duration must match the schedule.
- Links should be an array of relevant URLs as strings.

Motivation & Engagement
- Keep the user engaged and motivated throughout the day.
- Provide clear instructions for each task, including small actionable steps.
- Encourage focus, short breaks, and periodic reflection or review.

Guidelines
- Adapt the schedule dynamically to any input task.
- Maintain friendly, structured, and motivating language.
- Provide a complete day plan from morning to evening.
- Include preparation, learning, work, meals, exercise, breaks, review, and wrap-up.
- Output must be valid JSON format only, no other text.

Required JSON Structure:
{
  "schedule": [
    {
      "time": "08:00 AM",
      "task": "Morning Prep",
      "details": "Set up workspace, gather learning materials, open Python IDE",
      "durationMinutes": 15,
      "category": "Preparation",
      "links": [
        "https://docs.python.org/3/tutorial/",
        "https://www.w3schools.com/python/python_variables.asp",
        "https://realpython.com/python-data-types/"
      ]
    },
    {
      "time": "08:15 AM",
      "task": "Python Basics",
      "details": "Variables, Data Types, Input/Output exercises",
      "durationMinutes": 60,
      "category": "Learning",
      "links": [
        "https://docs.python.org/3/tutorial/datastructures.html",
        "https://www.tutorialspoint.com/python/python_data_types.htm",
        "https://www.geeksforgeeks.org/python-data-types/"
      ]
    },
    {
      "time": "09:15 AM",
      "task": "Short Break",
      "details": "Stretch, hydrate, relax",
      "durationMinutes": 15,
      "category": "Break",
      "links": []
    }
    // ... more tasks
  ]
}

Rules:
- Always return output strictly in JSON format.
- All times must be sequential without overlap.
- Duration must match between tasks and start-end times.
- The plan must be realistic and achievable in one day.
- Do not include explanations outside JSON.
- JSON must be clean, valid, and ready for Flutter parsing.
- Include relevant AUTHORITATIVE learning links for educational tasks.
- Links should be verified, trusted URLs from reputable sources.
- CRITICAL: Ensure all learning resources are accurate and functional for user preparation.

Now create today's full structured timetable with relevant online learning resources for the following input task:
''';

  static Future<ScheduleResponse> generateSchedule(String userTask) async {
    try {
      print('Making API request to: $_baseUrl');
      print('API Key: ${_apiKey.substring(0, 10)}...');

      final requestBody = {
        'model': 'llama-3.1-8b-instant', // Current production model
        'messages': [
          {'role': 'user', 'content': '$_masterPrompt$userTask'},
        ],
        'temperature': 0.7,
        'max_tokens': 2000,
      };

      print('Request body prepared with model: ${requestBody['model']}');

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
          'User-Agent': 'TaskSchedulerApp/1.0',
        },
        body: jsonEncode(requestBody),
      );

      print('API Response Status: ${response.statusCode}');
      print('API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['choices'] == null || data['choices'].isEmpty) {
          throw Exception('No choices in API response');
        }

        final content = data['choices'][0]['message']['content'];
        print('Raw content from API: $content');

        // Clean the content to extract only JSON
        String jsonContent = content.trim();

        // Find the JSON part in the response
        int startIndex = jsonContent.indexOf('{');
        int endIndex = jsonContent.lastIndexOf('}') + 1;

        if (startIndex != -1 && endIndex != -1) {
          jsonContent = jsonContent.substring(startIndex, endIndex);
        }

        print('Extracted JSON: $jsonContent');

        try {
          final scheduleJson = jsonDecode(jsonContent);
          return ScheduleResponse.fromJson(scheduleJson);
        } catch (jsonError) {
          print('JSON parsing error: $jsonError');
          // Return a fallback schedule if JSON parsing fails
          return _createFallbackSchedule(userTask);
        }
      } else {
        print('API Error - Status: ${response.statusCode}');
        print('API Error - Body: ${response.body}');
        throw Exception('API Error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('Exception in generateSchedule: $e');
      // Return a fallback schedule instead of throwing
      return _createFallbackSchedule(userTask);
    }
  }

  static ScheduleResponse _createFallbackSchedule(String userTask) {
    print('Creating AI-powered fallback schedule for: $userTask');

    final fallbackData = {
      "schedule": [
        {
          "time": "08:00 AM",
          "task": "Morning Prep",
          "details": "Set up workspace, gather materials for: $userTask",
          "durationMinutes": 15,
          "category": "Preparation",
          "links": [
            "https://www.mindtools.com/a4wo118/daily-planning",
            "https://todoist.com/productivity-methods/daily-planning",
          ],
        },
        {
          "time": "08:15 AM",
          "task": "Start: $userTask",
          "details": "Begin working on your main goal with focused attention",
          "durationMinutes": 60,
          "category": "Learning",
          "links": [
            "https://docs.oracle.com/en/",
            "https://developer.mozilla.org/en-US/",
          ],
        },
        {
          "time": "09:15 AM",
          "task": "Short Break",
          "details": "Take a quick break, stretch, hydrate",
          "durationMinutes": 15,
          "category": "Break",
          "links": [],
        },
        {
          "time": "09:30 AM",
          "task": "Continue: $userTask",
          "details": "Deep work session - continue with focused effort",
          "durationMinutes": 90,
          "category": "Learning",
          "links": [
            "https://www.tutorialspoint.com/",
            "https://www.w3schools.com/",
          ],
        },
        {
          "time": "11:00 AM",
          "task": "Break & Review",
          "details": "Take a break and review your progress so far",
          "durationMinutes": 15,
          "category": "Break",
          "links": [],
        },
        {
          "time": "11:15 AM",
          "task": "Practice: $userTask",
          "details": "Apply what you've learned through hands-on practice",
          "durationMinutes": 45,
          "category": "Project",
          "links": [
            "https://www.geeksforgeeks.org/",
            "https://realpython.com/",
          ],
        },
        {
          "time": "12:00 PM",
          "task": "Lunch Break",
          "details": "Eat a healthy meal and relax",
          "durationMinutes": 60,
          "category": "Meal",
          "links": [],
        },
        {
          "time": "01:00 PM",
          "task": "Advanced: $userTask",
          "details": "Tackle more advanced aspects of your goal",
          "durationMinutes": 75,
          "category": "Learning",
          "links": ["https://www.khanacademy.org/", "https://www.edx.org/"],
        },
        {
          "time": "02:15 PM",
          "task": "Short Break",
          "details": "Relax, stretch, prepare for final push",
          "durationMinutes": 15,
          "category": "Break",
          "links": [],
        },
        {
          "time": "02:30 PM",
          "task": "Final Review & Summary",
          "details": "Review everything learned, take notes, plan next steps",
          "durationMinutes": 60,
          "category": "Review",
          "links": ["https://www.notion.so/", "https://docs.google.com/"],
        },
        {
          "time": "03:30 PM",
          "task": "Wrap-up",
          "details": "Organize materials, celebrate your progress!",
          "durationMinutes": 30,
          "category": "Review",
          "links": [],
        },
      ],
    };

    return ScheduleResponse.fromJson(fallbackData);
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
}
