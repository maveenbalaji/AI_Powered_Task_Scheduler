import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/task_model.dart';
import '../services/database_service.dart';
import '../services/groq_api_service.dart';
import '../services/notification_service.dart';
import 'task_input_screen.dart';
import 'schedule_screen.dart';
import 'calendar_selection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<TaskModel> _todayTasks = [];
  bool _isLoading = false;
  DateTime _selectedDate = DateTime.now();
  String get _selectedDateString =>
      DateFormat('yyyy-MM-dd').format(_selectedDate);

  @override
  void initState() {
    super.initState();
    _loadTodayTasks();
  }

  Future<void> _loadTodayTasks() async {
    setState(() => _isLoading = true);
    try {
      final tasks = await DatabaseService.getTasksForDate(_selectedDate);
      setState(() => _todayTasks = tasks);
    } catch (e) {
      _showErrorSnackBar('Error loading tasks: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<void> _createNewSchedule() async {
    final dateSelection = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const CalendarSelectionScreen()),
    );

    if (dateSelection == null) return;

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => TaskInputScreen(dateSelection: dateSelection),
      ),
    );

    if (result != null && result.isNotEmpty) {
      await _generateScheduleFromTask(result, dateSelection);
    }
  }

  Future<void> _generateScheduleFromTask(
    String task,
    Map<String, dynamic> dateSelection,
  ) async {
    setState(() => _isLoading = true);

    try {
      await DatabaseService.clearAllTasks();
      await NotificationService.cancelAllNotifications();

      String schedulePrompt = task;

      if (dateSelection['type'] == 'single') {
        final selectedDate = dateSelection['date'] as DateTime;
        schedulePrompt +=
            ' on ${DateFormat('EEEE, MMMM d, yyyy').format(selectedDate)}';
        _selectedDate = selectedDate;
      } else if (dateSelection['type'] == 'range') {
        final startDate = dateSelection['start'] as DateTime;
        final endDate = dateSelection['end'] as DateTime;
        final duration = endDate.difference(startDate).inDays + 1;
        schedulePrompt +=
            ' over $duration days from ${DateFormat('MMMM d').format(startDate)} to ${DateFormat('MMMM d, yyyy').format(endDate)}';
        _selectedDate = startDate;
      }

      final scheduleResponse = await GroqApiService.generateSchedule(
        schedulePrompt,
      );

      final List<TaskModel> newTasks = [];
      final baseDate = dateSelection['type'] == 'single'
          ? dateSelection['date'] as DateTime
          : dateSelection['start'] as DateTime;

      for (final item in scheduleResponse.schedule) {
        final scheduledTime = _parseTimeString(item.time, baseDate);

        final taskModel = TaskModel(
          time: item.time,
          task: item.task,
          details: item.details,
          durationMinutes: item.durationMinutes,
          category: item.category,
          scheduledTime: scheduledTime,
          links: item.links,
        );

        final id = await DatabaseService.insertTask(taskModel);
        final taskWithId = taskModel.copyWith(id: id);
        newTasks.add(taskWithId);

        if (scheduledTime.isAfter(DateTime.now())) {
          await NotificationService.scheduleTaskNotification(taskWithId);
        }
      }

      setState(() => _todayTasks = newTasks);

      String successMessage;
      if (dateSelection['type'] == 'range') {
        final duration =
            (dateSelection['end'] as DateTime)
                .difference(dateSelection['start'] as DateTime)
                .inDays +
            1;
        successMessage =
            'Multi-day schedule created successfully! ${newTasks.length} tasks scheduled over $duration days.';
      } else {
        successMessage =
            'Schedule created successfully! ${newTasks.length} tasks added.';
      }

      _showSuccessSnackBar(successMessage);
      await _loadTodayTasks();
    } catch (e) {
      _showErrorSnackBar('Error generating schedule: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  DateTime _parseTimeString(String timeString, DateTime date) {
    try {
      final format = DateFormat('hh:mm a');
      final time = format.parse(timeString);
      return DateTime(date.year, date.month, date.day, time.hour, time.minute);
    } catch (e) {
      return DateTime.now().add(const Duration(hours: 1));
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'learning':
        return const Color(0xFF3B82F6);
      case 'break':
        return const Color(0xFF10B981);
      case 'meal':
        return const Color(0xFFF59E0B);
      case 'exercise':
        return const Color(0xFFEF4444);
      case 'review':
        return const Color(0xFF8B5CF6);
      case 'project':
        return const Color(0xFF06B6D4);
      case 'preparation':
        return const Color(0xFF6B7280);
      default:
        return const Color(0xFF3B82F6);
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'learning':
        return Icons.school;
      case 'break':
        return Icons.coffee;
      case 'meal':
        return Icons.restaurant;
      case 'exercise':
        return Icons.fitness_center;
      case 'review':
        return Icons.rate_review;
      case 'project':
        return Icons.build;
      case 'preparation':
        return Icons.settings;
      default:
        return Icons.task_alt;
    }
  }

  Future<void> _launchURL(String urlString) async {
    try {
      final Uri url = Uri.parse(urlString);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        _showErrorSnackBar('Could not launch $urlString');
      }
    } catch (e) {
      _showErrorSnackBar('Error opening link: $e');
    }
  }

  Future<void> _resetDatabase() async {
    setState(() => _isLoading = true);
    try {
      await DatabaseService.resetDatabase();
      setState(() => _todayTasks = []);
      _showSuccessSnackBar('Database reset successfully!');
    } catch (e) {
      _showErrorSnackBar('Error resetting database: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _goToPreviousDay() {
    setState(() {
      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
    });
    _loadTodayTasks();
  }

  void _goToNextDay() {
    setState(() {
      _selectedDate = _selectedDate.add(const Duration(days: 1));
    });
    _loadTodayTasks();
  }

  void _goToToday() {
    setState(() {
      _selectedDate = DateTime.now();
    });
    _loadTodayTasks();
  }

  Future<void> _selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2050),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF3B82F6), // orange/accent color
              onPrimary: Colors.white, // text on selected date
              onSurface: Colors.black, // default text color
            ),
            dialogBackgroundColor: Colors.white, // WHITE BG
          ),
          child: child!,
        );
      },
    );

    if (selectedDate != null) {
      setState(() {
        _selectedDate = selectedDate;
      });
      _loadTodayTasks();
    }
  }

  Widget _buildProfessionalEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.checklist_rtl,
              size: 48,
              color: Color(0xFF3B82F6),
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'Ready to boost your productivity?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111827),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          Text(
            'Let our AI create a personalized schedule that maximizes your focus and helps you achieve your goals.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF3B82F6).withOpacity(0.2),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: Color(0xFF3B82F6),
                  size: 16,
                ),
                SizedBox(width: 8),
                Text(
                  'Tap "New Schedule" to get started',
                  style: TextStyle(
                    color: Color(0xFF3B82F6),
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCleanTaskCard(TaskModel task, bool isUpcoming, bool isPast) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _getCategoryColor(task.category).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getCategoryIcon(task.category),
                color: _getCategoryColor(task.category),
                size: 20,
              ),
            ),
            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.task,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF111827),
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),

                  Text(
                    task.details,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 12,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              task.time,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${task.durationMinutes} min',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (task.links.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF3B82F6).withOpacity(0.1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.link,
                                size: 14,
                                color: const Color(0xFF3B82F6),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Resources:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF3B82F6),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: task.links.take(3).map((link) {
                              String displayText = link
                                  .replaceAll('https://', '')
                                  .replaceAll('http://', '')
                                  .split('/')[0];

                              if (displayText.startsWith('www.')) {
                                displayText = displayText.substring(4);
                              }

                              if (displayText.isNotEmpty) {
                                displayText =
                                    displayText[0].toUpperCase() +
                                    displayText.substring(1);
                              }

                              return GestureDetector(
                                onTap: () => _launchURL(link),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF3B82F6,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF3B82F6,
                                      ).withOpacity(0.2),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.open_in_new,
                                        size: 10,
                                        color: const Color(0xFF3B82F6),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        displayText,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF3B82F6),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 12),

            GestureDetector(
              onTap: () async {
                if (!task.isCompleted && task.id != null) {
                  await DatabaseService.markTaskCompleted(task.id!);
                  _loadTodayTasks();
                }
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: task.isCompleted
                      ? const Color(0xFF10B981).withOpacity(0.1)
                      : isUpcoming
                      ? const Color(0xFF3B82F6).withOpacity(0.1)
                      : isPast
                      ? Colors.grey.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  task.isCompleted
                      ? Icons.check_circle
                      : isUpcoming
                      ? Icons.schedule
                      : isPast
                      ? Icons.history
                      : Icons.play_circle_outline,
                  color: task.isCompleted
                      ? const Color(0xFF10B981)
                      : isUpcoming
                      ? const Color(0xFF3B82F6)
                      : isPast
                      ? Colors.grey
                      : Colors.orange,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('AI Task Scheduler'),
        backgroundColor: const Color(0xFF3B82F6),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadTodayTasks,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _resetDatabase,
            tooltip: 'Reset Database',
          ),
          IconButton(
            icon: const Icon(Icons.timeline_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ScheduleScreen(tasks: _todayTasks),
                ),
              );
            },
            tooltip: 'View Timeline',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF3B82F6),
                strokeWidth: 2,
              ),
            )
          : Container(
              color: const Color(0xFFF9FAFB),
              child: Column(
                children: [
                  // Professional Header Card
                  Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF3B82F6,
                                  ).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.calendar_today_rounded,
                                  color: Color(0xFF3B82F6),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hi Mark,',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const Text(
                                      'this is your to-do list',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF3B82F6,
                                  ).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.person,
                                  color: Color(0xFF3B82F6),
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              GestureDetector(
                                onTap: _goToPreviousDay,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.chevron_left,
                                    color: Colors.grey[600],
                                    size: 20,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              Expanded(
                                child: GestureDetector(
                                  onTap: _selectDate,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF3B82F6,
                                      ).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(
                                          0xFF3B82F6,
                                        ).withOpacity(0.2),
                                      ),
                                    ),
                                    child: Text(
                                      DateFormat(
                                        'EEEE, MMMM d',
                                      ).format(_selectedDate),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF3B82F6),
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 12),
                              GestureDetector(
                                onTap: _goToNextDay,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.chevron_right,
                                    color: Colors.grey[600],
                                    size: 20,
                                  ),
                                ),
                              ),

                              const SizedBox(width: 12),
                              GestureDetector(
                                onTap: _goToToday,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF3B82F6),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Today',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 16,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_todayTasks.length} tasks scheduled',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Expanded(
                    child: _todayTasks.isEmpty
                        ? _buildProfessionalEmptyState()
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: ListView.builder(
                              padding: const EdgeInsets.only(bottom: 100),
                              itemCount: _todayTasks.length,
                              itemBuilder: (context, index) {
                                final task = _todayTasks[index];
                                final isUpcoming = task.scheduledTime.isAfter(
                                  DateTime.now(),
                                );
                                final isPast =
                                    task.scheduledTime.isBefore(
                                      DateTime.now(),
                                    ) &&
                                    task.scheduledTime
                                        .add(
                                          Duration(
                                            minutes: task.durationMinutes,
                                          ),
                                        )
                                        .isBefore(DateTime.now());

                                return _buildCleanTaskCard(
                                  task,
                                  isUpcoming,
                                  isPast,
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3B82F6).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _createNewSchedule,
          backgroundColor: const Color(0xFF3B82F6),
          elevation: 0,
          icon: const Icon(Icons.add, color: Colors.white, size: 20),
          label: const Text(
            'New Schedule',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
