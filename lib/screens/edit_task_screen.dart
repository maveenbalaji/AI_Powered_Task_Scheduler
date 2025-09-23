import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/database_service.dart';

class EditTaskScreen extends StatefulWidget {
  final TaskModel task;

  const EditTaskScreen({super.key, required this.task});

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  late TextEditingController _taskController;
  late TextEditingController _detailsController;
  late TextEditingController _timeController;
  late TextEditingController _durationController;
  late TextEditingController _categoryController;
  late TextEditingController _linksController;
  late TaskPriority _selectedPriority;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _taskController = TextEditingController(text: widget.task.task);
    _detailsController = TextEditingController(text: widget.task.details);
    _timeController = TextEditingController(text: widget.task.time);
    _durationController = TextEditingController(
      text: widget.task.durationMinutes.toString(),
    );
    _categoryController = TextEditingController(text: widget.task.category);
    _linksController = TextEditingController(
      text: widget.task.links.join('\n'), // Join links with newlines
    );
    _selectedPriority = widget.task.priority;
    _isCompleted = widget.task.isCompleted;
  }

  @override
  void dispose() {
    _taskController.dispose();
    _detailsController.dispose();
    _timeController.dispose();
    _durationController.dispose();
    _categoryController.dispose();
    _linksController.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    try {
      // Parse links from multiline input
      List<String> links = _linksController.text
          .split('\n')
          .map((link) => link.trim())
          .where((link) => link.isNotEmpty)
          .toList();

      // Create updated task
      final updatedTask = widget.task.copyWith(
        task: _taskController.text,
        details: _detailsController.text,
        time: _timeController.text,
        durationMinutes: int.tryParse(_durationController.text) ?? 30,
        category: _categoryController.text,
        priority: _selectedPriority,
        isCompleted: _isCompleted,
        links: links,
      );

      // Update in database
      await DatabaseService.updateTask(updatedTask);

      if (mounted) {
        Navigator.pop(context, updatedTask);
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

  void _deleteTask() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: const Text('Are you sure you want to delete this task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await DatabaseService.deleteTask(widget.task.id!);
        Navigator.pop(context, null); // Return null to indicate deletion
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting task: $e'),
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
        title: const Text('Edit Task'),
        backgroundColor: const Color(0xFF3B82F6),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteTask,
            tooltip: 'Delete Task',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Task Title
            TextField(
              controller: _taskController,
              decoration: const InputDecoration(
                labelText: 'Task Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Task Details
            TextField(
              controller: _detailsController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Details',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Time and Duration Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _timeController,
                    decoration: const InputDecoration(
                      labelText: 'Time',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _durationController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Duration (min)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Category
            TextField(
              controller: _categoryController,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Priority Selection
            const Text(
              'Priority',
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
                children: TaskPriority.values.map((priority) {
                  final priorityName = priority.toString().split('.').last;
                  final priorityColor = _getPriorityColor(priority);

                  return RadioListTile<TaskPriority>(
                    title: Text(
                      priorityName[0].toUpperCase() + priorityName.substring(1),
                      style: TextStyle(
                        color: priorityColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    value: priority,
                    groupValue: _selectedPriority,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedPriority = value;
                        });
                      }
                    },
                    activeColor: priorityColor,
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Links
            TextField(
              controller: _linksController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Links (one per line)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            // Completion Status
            SwitchListTile(
              title: const Text('Mark as Completed'),
              value: _isCompleted,
              onChanged: (value) {
                setState(() {
                  _isCompleted = value;
                });
              },
              activeColor: Colors.green,
            ),
            const SizedBox(height: 32),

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
                  'Save Changes',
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
