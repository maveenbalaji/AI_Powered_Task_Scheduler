import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TaskInputScreen extends StatefulWidget {
  final Map<String, dynamic>? dateSelection;

  const TaskInputScreen({super.key, this.dateSelection});

  @override
  State<TaskInputScreen> createState() => _TaskInputScreenState();
}

class _TaskInputScreenState extends State<TaskInputScreen> {
  final TextEditingController _taskController = TextEditingController();
  final List<String> _predefinedTasks = [
    'Learn Python today',
    'Prepare for job interview',
    'Study for math exam',
    'Plan a healthy meal prep',
    'Organize home office',
    'Write a business proposal',
    'Learn guitar basics',
    'Prepare presentation slides',
    'Study Spanish vocabulary',
    'Complete fitness workout',
    'Read a programming book',
    'Plan weekend trip',
  ];

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  void _selectPredefinedTask(String task) {
    _taskController.text = task;
  }

  void _submitTask() {
    final task = _taskController.text.trim();
    if (task.isNotEmpty) {
      Navigator.pop(context, task);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a task or goal'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _getDateDisplayText() {
    if (widget.dateSelection == null) return '';

    if (widget.dateSelection!['type'] == 'single') {
      final date = widget.dateSelection!['date'] as DateTime;
      return 'Scheduled for ${DateFormat('EEEE, MMMM d, yyyy').format(date)}';
    } else if (widget.dateSelection!['type'] == 'range') {
      final start = widget.dateSelection!['start'] as DateTime;
      final end = widget.dateSelection!['end'] as DateTime;
      final duration = end.difference(start).inDays + 1;
      return 'Multi-day schedule: ${DateFormat('MMM d').format(start)} - ${DateFormat('MMM d, y').format(end)} ($duration days)';
    }
    return '';
  }

  Widget _buildStepItem(String number, String text, IconData icon) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, color: Colors.black87, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  IconData _getTaskIcon(String task) {
    final taskLower = task.toLowerCase();
    if (taskLower.contains('learn') || taskLower.contains('study')) {
      return Icons.school_outlined;
    } else if (taskLower.contains('prepare') ||
        taskLower.contains('presentation')) {
      return Icons.slideshow_outlined;
    } else if (taskLower.contains('exam') || taskLower.contains('test')) {
      return Icons.quiz_outlined;
    } else if (taskLower.contains('meal') || taskLower.contains('food')) {
      return Icons.restaurant_outlined;
    } else if (taskLower.contains('organize') || taskLower.contains('clean')) {
      return Icons.cleaning_services_outlined;
    } else if (taskLower.contains('business') ||
        taskLower.contains('proposal')) {
      return Icons.business_center_outlined;
    } else if (taskLower.contains('guitar') || taskLower.contains('music')) {
      return Icons.music_note_outlined;
    } else if (taskLower.contains('fitness') || taskLower.contains('workout')) {
      return Icons.fitness_center_outlined;
    } else if (taskLower.contains('read') || taskLower.contains('book')) {
      return Icons.menu_book_outlined;
    } else if (taskLower.contains('trip') || taskLower.contains('travel')) {
      return Icons.travel_explore_outlined;
    } else if (taskLower.contains('interview')) {
      return Icons.work_outline;
    } else {
      return Icons.task_alt_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('Create New Schedule'),
        backgroundColor: const Color(0xFF3B82F6),
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: false,
      ),
      body: Container(
        color: const Color(0xFFF9FAFB),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Professional Instructions Card
                Container(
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
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B82F6).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.auto_awesome,
                                color: Color(0xFF3B82F6),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Text(
                                'AI-Powered Scheduling',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF3B82F6).withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildStepItem(
                                '1',
                                'Enter your goal',
                                Icons.edit_outlined,
                              ),
                              const SizedBox(height: 10),
                              _buildStepItem(
                                '2',
                                'AI creates subtasks',
                                Icons.psychology_outlined,
                              ),
                              const SizedBox(height: 10),
                              _buildStepItem(
                                '3',
                                'Get complete schedule',
                                Icons.schedule_outlined,
                              ),
                              const SizedBox(height: 10),
                              _buildStepItem(
                                '4',
                                'Receive notifications',
                                Icons.notifications_outlined,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Selected Date Display
                if (widget.dateSelection != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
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
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            widget.dateSelection!['type'] == 'range'
                                ? Icons.date_range
                                : Icons.calendar_today,
                            color: const Color(0xFF3B82F6),
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _getDateDisplayText(),
                            style: const TextStyle(
                              color: Color(0xFF3B82F6),
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Task Input Section
                Container(
                  padding: const EdgeInsets.all(20),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.rocket_launch,
                              color: Color(0xFF3B82F6),
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'What would you like to accomplish?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        constraints: const BoxConstraints(minHeight: 80),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: TextField(
                          controller: _taskController,
                          decoration: const InputDecoration(
                            hintText:
                                'e.g., Learn Python, Prepare presentation, Study math...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.all(16),
                            prefixIcon: Icon(
                              Icons.edit_outlined,
                              color: Color(0xFF3B82F6),
                              size: 18,
                            ),
                            hintStyle: TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 14,
                            ),
                          ),
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Quick Start Templates Header
                Container(
                  padding: const EdgeInsets.all(20),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.category_outlined,
                              color: Color(0xFF3B82F6),
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Quick Start Templates:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Professional Grid View
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 3.2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemCount: _predefinedTasks.length,
                        itemBuilder: (context, index) {
                          final task = _predefinedTasks[index];
                          final colors = [
                            const Color(0xFF3B82F6),
                            const Color(0xFF10B981),
                            const Color(0xFFF59E0B),
                            const Color(0xFFEF4444),
                            const Color(0xFF8B5CF6),
                            const Color(0xFF06B6D4),
                          ];
                          final color = colors[index % colors.length];

                          return GestureDetector(
                            onTap: () => _selectPredefinedTask(task),
                            child: Container(
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: color.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Row(
                                  children: [
                                    Icon(
                                      _getTaskIcon(task),
                                      color: color,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        task,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF111827),
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 100), // Space for FAB
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submitTask,
        backgroundColor: const Color(0xFF3B82F6),
        elevation: 4,
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
        label: const Text(
          'Generate Schedule',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
