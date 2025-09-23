import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/priority_allocation_service.dart';

class ManualTaskScreen extends StatefulWidget {
  const ManualTaskScreen({super.key});

  @override
  State<ManualTaskScreen> createState() => _ManualTaskScreenState();
}

class _ManualTaskScreenState extends State<ManualTaskScreen> {
  final TextEditingController _taskController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();
  final TextEditingController _durationController = TextEditingController(
    text: '30',
  );
  final TextEditingController _categoryController = TextEditingController(
    text: 'Task',
  );

  TaskPriority _selectedPriority = TaskPriority.basic;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _usePriorityAllocation = false; // New flag for priority-based allocation

  List<String> _suggestedCategories = [
    'Task',
    'Learning',
    'Project',
    'Meeting',
    'Review',
    'Preparation',
  ];

  @override
  void dispose() {
    _taskController.dispose();
    _detailsController.dispose();
    _durationController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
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
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF3B82F6),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF3B82F6),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  String _formatSelectedDateTime() {
    final DateTime scheduledDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    return DateFormat('hh:mm a').format(scheduledDateTime);
  }

  Future<void> _saveTask() async {
    if (_taskController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a task title'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final int duration = int.tryParse(_durationController.text) ?? 30;

      final DateTime scheduledDateTime = _usePriorityAllocation
          ? PriorityAllocationService.calculateOptimalDate(
              TaskModel(
                time: '',
                task: '',
                details: '',
                durationMinutes: 0,
                category: '',
                scheduledTime: DateTime.now(),
                priority: _selectedPriority,
              ),
              DateTime.now(),
            )
          : DateTime(
              _selectedDate.year,
              _selectedDate.month,
              _selectedDate.day,
              _selectedTime.hour,
              _selectedTime.minute,
            );

      final TaskModel task = TaskModel(
        task: _taskController.text,
        details: _detailsController.text,
        time: _formatSelectedDateTime(),
        durationMinutes: duration,
        category: _categoryController.text,
        scheduledTime: scheduledDateTime,
        priority: _selectedPriority,
        links: const [],
      );

      final int taskId = await DatabaseService.insertTask(task);
      final TaskModel taskWithId = task.copyWith(id: taskId);

      // Schedule notification if the task is in the future
      if (scheduledDateTime.isAfter(DateTime.now())) {
        await NotificationService.scheduleTaskNotification(taskWithId);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving task: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return Colors.grey;
      case TaskPriority.basic:
        return Colors.green;
      case TaskPriority.moderate:
        return Colors.yellow;
      case TaskPriority.high:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('Manual Task Scheduling'),
        backgroundColor: const Color(0xFF3B82F6),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Task Title
            const Text(
              'Task Title',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _taskController,
              decoration: const InputDecoration(
                hintText: 'Enter task title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Task Details
            const Text(
              'Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Enter task details',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Priority Selection
            const Text(
              'Priority Level',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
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
              child: Column(
                children: [
                  RadioListTile<TaskPriority>(
                    title: const Text(
                      'High Priority',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: const Text('Requires immediate attention'),
                    value: TaskPriority.high,
                    groupValue: _selectedPriority,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedPriority = value;
                        });
                      }
                    },
                    activeColor: Colors.red,
                  ),
                  RadioListTile<TaskPriority>(
                    title: const Text(
                      'Moderate Priority',
                      style: TextStyle(
                        color: Colors.yellow,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: const Text('Important but not urgent'),
                    value: TaskPriority.moderate,
                    groupValue: _selectedPriority,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedPriority = value;
                        });
                      }
                    },
                    activeColor: Colors.yellow,
                  ),
                  RadioListTile<TaskPriority>(
                    title: const Text(
                      'Basic Priority',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: const Text('Regular tasks to complete'),
                    value: TaskPriority.basic,
                    groupValue: _selectedPriority,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedPriority = value;
                        });
                      }
                    },
                    activeColor: Colors.green,
                  ),
                  RadioListTile<TaskPriority>(
                    title: const Text(
                      'Low Priority',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: const Text('Can be done when time permits'),
                    value: TaskPriority.low,
                    groupValue: _selectedPriority,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedPriority = value;
                        });
                      }
                    },
                    activeColor: Colors.grey,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Priority-based allocation toggle
            SwitchListTile(
              title: const Text('Auto-allocate based on priority'),
              subtitle: const Text(
                'Automatically schedule task based on priority level',
              ),
              value: _usePriorityAllocation,
              onChanged: (value) {
                setState(() {
                  _usePriorityAllocation = value;
                });
              },
              activeColor: const Color(0xFF3B82F6),
            ),
            const SizedBox(height: 16),

            // Duration and Category Row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Duration (min)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: '30',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _categoryController.text,
                        items: _suggestedCategories
                            .map(
                              (category) => DropdownMenuItem(
                                value: category,
                                child: Text(
                                  category,
                                  style: const TextStyle(color: Colors.black),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _categoryController.text = value;
                            });
                          }
                        },
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                        dropdownColor: Colors.white,
                        style: const TextStyle(color: Colors.black),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Date and Time Selection (only shown when not using priority allocation)
            if (!_usePriorityAllocation) ...[
              const Text(
                'Schedule',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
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
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Date'),
                      subtitle: Text(
                        DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _selectDate,
                    ),
                    const Divider(),
                    ListTile(
                      title: const Text('Time'),
                      subtitle: Text(
                        DateFormat('hh:mm a').format(
                          DateTime(
                            _selectedDate.year,
                            _selectedDate.month,
                            _selectedDate.day,
                            _selectedTime.hour,
                            _selectedTime.minute,
                          ),
                        ),
                      ),
                      trailing: const Icon(Icons.access_time),
                      onTap: _selectTime,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Save Task',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
