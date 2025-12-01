import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'add_habit_screen.dart';
import '../../models/habit_model.dart';
import '../../services/habit_service.dart';

class HabitPage extends StatefulWidget {
  const HabitPage({super.key});

  @override
  State<HabitPage> createState() => _HabitPageState();
}

class _HabitPageState extends State<HabitPage> {
  DateTime _selectedDate = DateTime.now();
  final List<String> _weekDays = ['Th 2', 'Th 3', 'Th 4', 'Th 5', 'Th 6', 'Th 7', 'CN'];
  final List<String> _groupOrder = ["Sáng", "Trưa", "Chiều", "Tối", "Khác"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        title: const Text('Thói quen', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today, color: Colors.black54),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2023),
                lastDate: DateTime(2030),
              );
              if (picked != null) setState(() => _selectedDate = picked);
            },
          ),
        ],
      ),
      floatingActionButton: SizedBox(
        height: 65.0, width: 65.0,
        child: FloatingActionButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AddHabitScreen())),
          shape: const CircleBorder(),
          backgroundColor: Colors.blue,
          elevation: 8.0,
          child: const Icon(Icons.add, color: Colors.white, size: 38),
        ),
      ),
      body: Column(
        children: [
          _buildCalendarView(),
          Expanded(
            child: StreamBuilder<List<Habit>>(
              stream: HabitService.instance.getHabitsByDate(_selectedDate),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text("Lỗi tải dữ liệu"));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final habits = snapshot.data!;
                if (habits.isEmpty) return _buildEmptyState();

                Map<String, List<Habit>> groupedHabits = {};
                for (var group in _groupOrder) {
                  groupedHabits[group] = [];
                }
                for (var habit in habits) {
                  if (groupedHabits.containsKey(habit.group)) {
                    groupedHabits[habit.group]!.add(habit);
                  } else {
                    groupedHabits['Khác']!.add(habit);
                  }
                }

                return ListView(
                  padding: const EdgeInsets.only(bottom: 80),
                  children: _groupOrder.map((groupName) {
                    final groupList = groupedHabits[groupName]!;
                    if (groupList.isEmpty) return const SizedBox.shrink();
                    return HabitGroupSection(
                      groupName: groupName, 
                      habits: groupList,
                      selectedDate: _selectedDate, 
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.alarm, size: 100, color: Colors.blue.shade200),
          const SizedBox(height: 20),
          const Text("Hãy cùng nhau phát triển mỗi ngày", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),),
          const SizedBox(height: 8),
          const Text("Mọi việc nhỏ đều quan trọng", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    DateTime startOfWeek = _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));

    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 16.0), 
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, 
        children: List.generate(7, (index) {
          final dayName = _weekDays[index];
          final date = startOfWeek.add(Duration(days: index));
          final isSelected = date.year == _selectedDate.year && date.month == _selectedDate.month && date.day == _selectedDate.day;

          return GestureDetector(
            onTap: () => setState(() => _selectedDate = date),
            child: Container(
              width: 40,
              color: Colors.transparent,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(dayName, style: TextStyle(fontSize: 14, color: isSelected ? Colors.blue : Colors.grey)),
                  const SizedBox(height: 6),
                  Container(
                    width: 40, height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.blue : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(DateFormat('d').format(date), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black)),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class HabitGroupSection extends StatefulWidget {
  final String groupName;
  final List<Habit> habits;
  // [SỬA LỖI] Thêm khai báo biến selectedDate
  final DateTime selectedDate;

  const HabitGroupSection({
    super.key, 
    required this.groupName, 
    required this.habits,
    required this.selectedDate, // Yêu cầu truyền vào
  });

  @override
  State<HabitGroupSection> createState() => _HabitGroupSectionState();
}

class _HabitGroupSectionState extends State<HabitGroupSection> {
  bool _isExpanded = true;

  void _showDeleteDialog(Habit habit) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xóa thói quen"),
        content: Text("Bạn có chắc muốn xóa '${habit.title}' không?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await HabitService.instance.deleteHabit(habit.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa thành công")));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Xóa", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 5.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.groupName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                Row(
                  children: [
                    Text("${widget.habits.length}", style: const TextStyle(color: Colors.grey, fontSize: 14)),
                    const SizedBox(width: 8),
                    Icon(_isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right, color: Colors.grey, size: 20),
                  ],
                ),
              ],
            ),
          ),
          if (_isExpanded) ...[
            const SizedBox(height: 10),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.habits.length,
              separatorBuilder: (context, index) => const Divider(height: 20, color: Colors.transparent),
              itemBuilder: (context, index) => _buildHabitItem(widget.habits[index]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHabitItem(Habit habit) {
    // [SỬA LỖI] Sử dụng widget.selectedDate đã được khai báo
    bool isCompleted = habit.isCompletedOnDate(widget.selectedDate);
    
    bool showDetail = habit.targetDetails.isNotEmpty && habit.targetDetails != "Đạt được tất cả";

    return GestureDetector(
      // [SỬA LỖI] Truyền widget.selectedDate vào hàm toggle
      onTap: () async => await HabitService.instance.toggleCheckIn(habit, widget.selectedDate),
      onLongPress: () => _showDeleteDialog(habit),
      child: Container( 
        color: Colors.transparent,
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: isCompleted ? habit.color.withOpacity(0.2) : habit.color.withOpacity(0.1),
                shape: BoxShape.circle,
                border: isCompleted ? Border.all(color: habit.color, width: 2) : null,
              ),
              child: isCompleted 
                ? Icon(Icons.check, color: habit.color, size: 24)
                : Center(child: Text(habit.iconCode, style: const TextStyle(fontSize: 20))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.title, 
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, decoration: isCompleted ? TextDecoration.lineThrough : null, color: isCompleted ? Colors.grey : Colors.black87)
                  ),
                  if (showDetail)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        habit.targetDetails, 
                        style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic),
                      ),
                    )
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${habit.totalCompleted}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Text('Tổng ngày', style: TextStyle(color: Colors.grey, fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}