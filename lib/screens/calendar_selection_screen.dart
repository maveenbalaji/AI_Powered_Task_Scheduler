import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class CalendarSelectionScreen extends StatefulWidget {
  const CalendarSelectionScreen({super.key});

  @override
  State<CalendarSelectionScreen> createState() =>
      _CalendarSelectionScreenState();
}

class _CalendarSelectionScreenState extends State<CalendarSelectionScreen>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  RangeSelectionMode _rangeSelectionMode = RangeSelectionMode.toggledOff;

  // Selection mode: single or range
  bool _isRangeMode = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();

    // Initialize with today's date, but ensure it's within bounds (2000-2050)
    final today = DateTime.now();
    final minDate = DateTime(2000, 1, 1);
    final maxDate = DateTime(2050, 12, 31);

    if (today.isBefore(minDate)) {
      _selectedDay = minDate;
      _focusedDay = minDate;
    } else if (today.isAfter(maxDate)) {
      _selectedDay = maxDate;
      _focusedDay = maxDate;
    } else {
      _selectedDay = today;
      _focusedDay = today;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // Helper method to ensure date is within valid bounds
  DateTime _clampDateToBounds(DateTime date) {
    final minDate = DateTime(2000, 1, 1);
    final maxDate = DateTime(2050, 12, 31);

    if (date.isBefore(minDate)) {
      return minDate;
    } else if (date.isAfter(maxDate)) {
      return maxDate;
    }
    return date;
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
        _rangeStart = null; // Important to clean those
        _rangeEnd = null;
        _rangeSelectionMode = RangeSelectionMode.toggledOff;
      });
    }
  }

  void _onRangeSelected(DateTime? start, DateTime? end, DateTime focusedDay) {
    setState(() {
      _selectedDay = null;
      _focusedDay = focusedDay;
      _rangeStart = start;
      _rangeEnd = end;
      _rangeSelectionMode = RangeSelectionMode.toggledOn;
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isRangeMode = !_isRangeMode;
      _selectedDay = _isRangeMode ? null : DateTime.now();
      _rangeStart = null;
      _rangeEnd = null;
      _rangeSelectionMode = _isRangeMode
          ? RangeSelectionMode.toggledOn
          : RangeSelectionMode.toggledOff;
    });
  }

  void _confirmSelection() {
    if (_isRangeMode && _rangeStart != null && _rangeEnd != null) {
      // Return date range
      Navigator.pop(context, {
        'type': 'range',
        'start': _rangeStart,
        'end': _rangeEnd,
      });
    } else if (!_isRangeMode && _selectedDay != null) {
      // Return single date
      Navigator.pop(context, {'type': 'single', 'date': _selectedDay});
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isRangeMode
                ? 'Please select a date range'
                : 'Please select a date',
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  String _getSelectionSummary() {
    if (_isRangeMode) {
      if (_rangeStart != null && _rangeEnd != null) {
        final duration = _rangeEnd!.difference(_rangeStart!).inDays + 1;
        return '${DateFormat('MMM d').format(_rangeStart!)} - '
            '${DateFormat('MMM d, y').format(_rangeEnd!)} ($duration days)';
      } else if (_rangeStart != null) {
        return 'Select end date (started ${DateFormat('MMM d').format(_rangeStart!)})';
      } else {
        return 'Select start and end dates for your schedule';
      }
    } else {
      if (_selectedDay != null) {
        return DateFormat('EEEE, MMMM d, y').format(_selectedDay!);
      } else {
        return 'Select a date for your schedule';
      }
    }
  }

  Widget _buildQuickDateButton(String label, DateTime date, IconData icon) {
    final isSelected =
        !_isRangeMode && _selectedDay != null && isSameDay(_selectedDay!, date);

    return Expanded(
      child: Semantics(
        label: 'Quick select $label',
        button: true,
        child: GestureDetector(
          onTap: () {
            if (!_isRangeMode) {
              setState(() {
                _selectedDay = date;
                _focusedDay = date;
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF4ECDC4)
                  : Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF4ECDC4)
                    : Colors.white.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withOpacity(0.8),
                  size: 20,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withOpacity(0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormat('MMM d').format(date),
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withOpacity(0.7),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildYearSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _focusedDay.year,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black),
          dropdownColor: const Color(0xFF2C3E50),
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
          ),
          items: List.generate(51, (index) {
            final year = 2000 + index; // Years 2000 to 2050
            return DropdownMenuItem<int>(value: year, child: Text('$year'));
          }),
          onChanged: (year) {
            if (year != null) {
              setState(() {
                // Create new focused day and ensure it's within bounds
                final newFocusedDay = _clampDateToBounds(
                  DateTime(year, _focusedDay.month, 1),
                );
                _focusedDay = newFocusedDay;

                // Reset selections when changing year to avoid date conflicts
                if (!_isRangeMode) {
                  _selectedDay = null;
                } else {
                  _rangeStart = null;
                  _rangeEnd = null;
                }
              });
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text('Select Schedule Date'),
        backgroundColor: const Color(0xFF3B82F6),
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _toggleSelectionMode,
            icon: Icon(_isRangeMode ? Icons.today : Icons.date_range),
            tooltip: _isRangeMode ? 'Single Date Mode' : 'Date Range Mode',
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            children: [
              // Header with instructions and quick date buttons
              Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4ECDC4), Color(0xFF45B7D1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4ECDC4).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _isRangeMode ? Icons.date_range : Icons.today,
                              color: Colors.black,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isRangeMode
                                      ? 'Select Date Range'
                                      : 'Select Date',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _getSelectionSummary(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildYearSelector(),
                        ],
                      ),

                      // Quick date buttons (only in single date mode)
                      if (!_isRangeMode) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _buildQuickDateButton(
                              'Today',
                              DateTime.now(),
                              Icons.today,
                            ),
                            const SizedBox(width: 8),
                            _buildQuickDateButton(
                              'Tomorrow',
                              DateTime.now().add(const Duration(days: 1)),
                              Icons.skip_next,
                            ),
                            const SizedBox(width: 8),
                            _buildQuickDateButton(
                              'Next Week',
                              DateTime.now().add(const Duration(days: 7)),
                              Icons.next_week,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Calendar
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight:
                            350, // Reduce height further to prevent overflow
                      ),
                      child: TableCalendar<Event>(
                        firstDay: DateTime(2000, 1, 1),
                        lastDay: DateTime(2050, 12, 31),
                        focusedDay: _focusedDay,
                        calendarFormat: _calendarFormat,
                        rangeSelectionMode: _rangeSelectionMode,
                        eventLoader: (day) => [],

                        // Disable animations to prevent shape conflicts
                        pageAnimationEnabled: false,
                        pageJumpingEnabled: false,

                        // Start week on Monday for better consistency
                        startingDayOfWeek: StartingDayOfWeek.monday,

                        // Style configurations
                        calendarStyle: CalendarStyle(
                          outsideDaysVisible: false,
                          weekendTextStyle: const TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                          holidayTextStyle: const TextStyle(
                            color: Color(0xFFFF6B35),
                            fontWeight: FontWeight.w600,
                          ),

                          // Weekdays (Monday-Friday preference)
                          defaultTextStyle: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w500,
                          ),

                          // Cell padding and size - reduce margins to save space
                          cellMargin: const EdgeInsets.all(2),
                          cellPadding: EdgeInsets.zero,
                          markersMaxCount: 3,

                          // Use decorations for highlighting
                          selectedDecoration: BoxDecoration(
                            color: const Color(
                              0xFF3B82F6,
                            ), // orange/accent color
                            shape: BoxShape.circle,
                          ),
                          todayDecoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.3),
                            shape: BoxShape.circle,
                          ),
                          defaultDecoration: const BoxDecoration(),
                          weekendDecoration: const BoxDecoration(),
                          outsideDecoration: const BoxDecoration(),
                          disabledDecoration: const BoxDecoration(),
                          holidayDecoration: const BoxDecoration(),
                          rangeStartDecoration: BoxDecoration(
                            color: const Color(
                              0xFF3B82F6,
                            ), // orange/accent color
                            shape: BoxShape.circle,
                          ),
                          rangeEndDecoration: BoxDecoration(
                            color: const Color(
                              0xFF3B82F6,
                            ), // orange/accent color
                            shape: BoxShape.circle,
                          ),

                          // Text styles for selected days
                          selectedTextStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          todayTextStyle: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),

                        // Header style
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: true,
                          titleCentered: true,
                          formatButtonShowsNext: false,
                          formatButtonDecoration: BoxDecoration(
                            color: Color(0xFF3B82F6),
                            shape: BoxShape.circle,
                          ),
                          formatButtonTextStyle: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          leftChevronIcon: Icon(
                            Icons.chevron_left,
                            color: Colors.black,
                            size: 20,
                          ),
                          rightChevronIcon: Icon(
                            Icons.chevron_right,
                            color: Colors.black,
                            size: 20,
                          ),
                          titleTextStyle: TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          headerPadding: EdgeInsets.symmetric(vertical: 8),
                        ),

                        // Days of week style
                        daysOfWeekStyle: const DaysOfWeekStyle(
                          weekendStyle: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          weekdayStyle: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),

                        // Callbacks
                        selectedDayPredicate: (day) {
                          return isSameDay(_selectedDay, day);
                        },
                        rangeStartDay: _rangeStart,
                        rangeEndDay: _rangeEnd,
                        onDaySelected: _isRangeMode ? null : _onDaySelected,
                        onRangeSelected: _isRangeMode ? _onRangeSelected : null,
                        onFormatChanged: (format) {
                          if (_calendarFormat != format) {
                            setState(() {
                              _calendarFormat = format;
                            });
                          }
                        },
                        onPageChanged: (focusedDay) {
                          setState(() {
                            _focusedDay = focusedDay;
                          });
                        },
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom action button
              Container(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF3B82F6).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _confirmSelection,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            _isRangeMode
                                ? 'Create Multi-Day Schedule'
                                : 'Create Schedule',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Event class for calendar (can be extended for future features)
class Event {
  final String title;

  const Event(this.title);

  @override
  String toString() => title;
}
