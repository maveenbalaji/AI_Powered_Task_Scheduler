import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../services/database_service.dart';

// Move data classes to top level
class CategoryData {
  final String category;
  final int taskCount;
  final Color color;

  CategoryData(this.category, this.taskCount, this.color);
}

class PriorityData {
  final String priority;
  final int taskCount;
  final Color color;

  PriorityData(this.priority, this.taskCount, this.color);
}

class CompletionData {
  final String status;
  final int count;
  final Color color;

  CompletionData(this.status, this.count, this.color);
}

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  List<TaskModel> _tasks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    try {
      final tasks = await DatabaseService.getAllTasks();
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading tasks: $e')));
    }
  }

  // Generate data for charts
  List<CategoryData> _getCategoryData() {
    final categoryMap = <String, int>{};

    for (var task in _tasks) {
      categoryMap[task.category] = (categoryMap[task.category] ?? 0) + 1;
    }

    final colorPalette = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.red,
      Colors.purple,
      Colors.teal,
      Colors.grey,
    ];

    final List<CategoryData> data = [];
    int colorIndex = 0;

    categoryMap.forEach((category, count) {
      data.add(
        CategoryData(
          category,
          count,
          colorPalette[colorIndex % colorPalette.length],
        ),
      );
      colorIndex++;
    });

    return data;
  }

  List<PriorityData> _getPriorityData() {
    final priorityMap = <TaskPriority, int>{};

    for (var task in _tasks) {
      priorityMap[task.priority] = (priorityMap[task.priority] ?? 0) + 1;
    }

    final priorityNames = {
      TaskPriority.low: 'Low',
      TaskPriority.basic: 'Basic',
      TaskPriority.moderate: 'Moderate',
      TaskPriority.high: 'High',
    };

    final colorPalette = [Colors.grey, Colors.green, Colors.yellow, Colors.red];

    final List<PriorityData> data = [];
    int colorIndex = 0;

    priorityMap.forEach((priority, count) {
      data.add(
        PriorityData(
          priorityNames[priority] ?? priority.toString(),
          count,
          colorPalette[colorIndex % colorPalette.length],
        ),
      );
      colorIndex++;
    });

    return data;
  }

  List<CompletionData> _getCompletionData() {
    int completed = 0;
    int pending = 0;

    for (var task in _tasks) {
      if (task.isCompleted) {
        completed++;
      } else {
        pending++;
      }
    }

    return [
      CompletionData('Completed', completed, Colors.green),
      CompletionData('Pending', pending, Colors.orange),
    ];
  }

  int _getTotalTasks() => _tasks.length;

  int _getCompletedTasks() => _tasks.where((task) => task.isCompleted).length;

  double _getCompletionRate() =>
      _tasks.isEmpty ? 0 : _getCompletedTasks() / _tasks.length * 100;

  int _getTotalDuration() =>
      _tasks.fold(0, (sum, task) => sum + task.durationMinutes);

  // Helper method to format duration in hours and minutes
  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return '$minutes min';
    }

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (remainingMinutes == 0) {
      return '${hours}h';
    }

    return '${hours}h ${remainingMinutes}m';
  }

  // Simple chart widgets using Flutter's built-in widgets
  Widget _buildCategoryChart() {
    final data = _getCategoryData();

    if (data.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        itemBuilder: (context, index) {
          final item = data[index];
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 16),
            child: Column(
              children: [
                Text(
                  item.category,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    width: 30,
                    decoration: BoxDecoration(
                      color: item.color.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: item.color),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('${item.taskCount}'),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPriorityChart() {
    final data = _getPriorityData();

    if (data.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        itemBuilder: (context, index) {
          final item = data[index];
          return Container(
            width: 100,
            margin: const EdgeInsets.only(right: 16),
            child: Column(
              children: [
                Text(
                  item.priority,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    width: 30,
                    decoration: BoxDecoration(
                      color: item.color.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: item.color),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('${item.taskCount}'),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompletionChart() {
    final data = _getCompletionData();

    if (data.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final total = data.fold(0, (sum, item) => sum + item.count);

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: data.map((item) {
                final percentage = total > 0 ? (item.count / total) * 100 : 0;
                return Expanded(
                  flex: item.count,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: item.color.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: item.color),
                    ),
                    child: Center(
                      child: Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: data.map((item) {
              return Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${item.status} (${item.count})',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(width: 16),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2C3E50),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.analytics_outlined, size: 28),
            SizedBox(width: 8),
            Text('Productivity Insights'),
          ],
        ),
        backgroundColor: const Color(0xFF3B82F6),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTasks,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Stats
                    const Text(
                      'Summary',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildStatCard(
                          'Total Tasks',
                          NumberFormat('#,##0').format(_getTotalTasks()),
                          Icons.list_alt_outlined,
                          Colors.blue,
                        ),
                        _buildStatCard(
                          'Completed',
                          NumberFormat('#,##0').format(_getCompletedTasks()),
                          Icons.check_circle_outline,
                          Colors.green,
                        ),
                        _buildStatCard(
                          'Completion Rate',
                          NumberFormat(
                                '#,##0.0#',
                              ).format(_getCompletionRate()) +
                              '%',
                          Icons.percent_outlined,
                          Colors.orange,
                        ),
                        _buildStatCard(
                          'Total Time',
                          _formatDuration(_getTotalDuration()),
                          Icons.timer_outlined,
                          Colors.purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Category Distribution
                    const Text(
                      'Task Categories',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: _buildCategoryChart(),
                    ),
                    const SizedBox(height: 24),

                    // Priority Distribution
                    const Text(
                      'Task Priorities',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: _buildPriorityChart(),
                    ),
                    const SizedBox(height: 24),

                    // Completion Status
                    const Text(
                      'Completion Status',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: _buildCompletionChart(),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
