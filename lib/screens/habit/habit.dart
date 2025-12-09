import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'add_habit_screen.dart';
import '../../../models/habit_model.dart';
import '../../../services/habit_service.dart';
import '../../statistics/habit_statistics_page.dart';

class HabitPage extends StatefulWidget {
  const HabitPage({super.key});

  @override
  State<HabitPage> createState() => _HabitPageState();
}

class _HabitPageState extends State<HabitPage> {
  DateTime _selectedDate = DateTime.now();
  final List<String> _weekDays = ['Th 2', 'Th 3', 'Th 4', 'Th 5', 'Th 6', 'Th 7', 'CN'];
  final List<String> _groupOrder = ["Sáng", "Trưa", "Chiều", "Tối", "Khác"];

  void _changeWeek(int days) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
    });
  }

  void _jumpToToday() {
    setState(() {
      _selectedDate = DateTime.now();
    });
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _showHabitDetailDialog(Habit habit) {
    showDialog(
      context: context,
      barrierDismissible: false, // Không cho bấm ra ngoài khi đang xử lý
      builder: (context) {
        // Biến trạng thái xử lý (Loading)
        bool isProcessing = false;

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            
            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('habits').doc(habit.id).snapshots(),
              builder: (context, snapshot) {
                
                // Lấy dữ liệu mới nhất
                Habit currentHabit = habit;
                if (snapshot.hasData && snapshot.data!.exists) {
                  currentHabit = Habit.fromMap(snapshot.data!.data() as Map<String, dynamic>, snapshot.data!.id);
                }

                bool isCompleted = currentHabit.isCompletedOnDate(_selectedDate);
                
                String bottomText = (currentHabit.targetDetails.isNotEmpty && currentHabit.targetDetails != "Đạt được tất cả")
                    ? currentHabit.targetDetails
                    : "Tổng cộng: ${currentHabit.totalCompleted} ngày";

                return Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20), 
                    decoration: BoxDecoration(
                      color: Color(currentHabit.colorValue).withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 5))
                      ]
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Hàng nút Đóng / Xóa
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white, size: 28),
                              // Chỉ cho đóng khi không đang xử lý
                              onPressed: isProcessing ? null : () => Navigator.pop(context),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
                              onPressed: isProcessing ? null : () {
                                showDialog(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text("Xóa thói quen?"),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(c), child: const Text("Hủy")),
                                      TextButton(
                                        onPressed: () async {
                                          Navigator.pop(c); Navigator.pop(context);
                                          await HabitService.instance.deleteHabit(currentHabit.id);
                                        }, 
                                        child: const Text("Xóa", style: TextStyle(color: Colors.red))
                                      ),
                                    ],
                                  )
                                );
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        // Icon to
                        Container(
                          width: 100, height: 100,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(currentHabit.iconCode, style: const TextStyle(fontSize: 50)),
                        ),
                        
                        const SizedBox(height: 20),

                        // Tiêu đề
                        Text(
                          currentHabit.title,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        
                        if (currentHabit.description.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            currentHabit.description,
                            style: const TextStyle(fontSize: 16, color: Colors.white70, fontStyle: FontStyle.italic),
                            textAlign: TextAlign.center,
                          ),
                        ],

                        const SizedBox(height: 40),

                        // --- NÚT CHECK TRÒN TO (CÓ KHÓA KHI BẤM) ---
                        GestureDetector(
                          onTap: isProcessing ? null : () async {
                            // 1. Khóa nút ngay lập tức
                            setStateDialog(() {
                              isProcessing = true;
                            });

                            // 2. Gọi Server cập nhật
                            await HabitService.instance.toggleCheckIn(currentHabit, _selectedDate);

                            // 3. Mở khóa sau khi xong (Nếu dialog còn mở)
                            if (context.mounted) {
                              setStateDialog(() {
                                isProcessing = false;
                              });
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 90, height: 90,
                            decoration: BoxDecoration(
                              color: isCompleted ? Colors.white : Colors.white.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: isCompleted 
                                ? [BoxShadow(color: Colors.white.withValues(alpha: 0.5), blurRadius: 20, spreadRadius: 2)]
                                : []
                            ),
                            child: isProcessing
                                ? const Padding(
                                    padding: EdgeInsets.all(25.0),
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                                  )
                                : Icon(
                                    Icons.check,
                                    color: isCompleted ? Color(currentHabit.colorValue) : Colors.white.withValues(alpha: 0.5),
                                    size: 50,
                                  ),
                          ),
                        ),
                        
                        const SizedBox(height: 15),
                        
                        Text(
                          isProcessing 
                              ? "Đang xử lý..." 
                              : (isCompleted ? "Đã hoàn thành!" : "Bấm để hoàn thành"),
                          style: const TextStyle(
                            color: Colors.white, 
                            fontSize: 16, 
                            fontWeight: FontWeight.w500
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Mục tiêu
                        Container(
                          height: 4, width: 40,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(2)),
                        ),
                        
                        Text(
                          bottomText,
                          style: const TextStyle(color: Colors.white, fontSize: 15),
                        ),
                        
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              }
            );
          }
        );
      },
    );
  }
  void _confirmCleanup() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cleaning_services, color: Colors.red),
            SizedBox(width: 8),
            Text("Dọn dẹp thói quen"),
          ],
        ),
        content: const Text(
          "Hành động này sẽ XÓA VĨNH VIỄN các thói quen:\n\n"
          "1. Đã hoàn thành đủ mục tiêu (Target).\n"
          "2. Đã kết thúc từ những ngày trước.\n\n"
          "Lưu ý: Những thói quen vừa hoàn thành HÔM NAY sẽ được giữ lại.",
          style: TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              
              // Hiện loading nhẹ
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đang quét và dọn dẹp...")));
              
              // Gọi hàm Service mới
              int count = await HabitService.instance.cleanupFinishedHabits();
              
              if (mounted) {
                if (count > 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Đã xóa $count thói quen cũ đã hoàn thành!"), backgroundColor: Colors.green),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Không có thói quen cũ nào cần xóa."), backgroundColor: Colors.blue),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Dọn dẹp ngay", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        title: const Text('Thói quen', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          // Nút Thống kê Habit
          IconButton(
            icon: const Icon(Icons.bar_chart, color: Colors.blue),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const HabitStatisticsPage()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.cleaning_services_outlined, color: Colors.redAccent),
            tooltip: "Dọn thói quen cũ",
            onPressed: _confirmCleanup,
          ),
          IconButton(
            tooltip: "Về hôm nay",
            icon: const Icon(Icons.event_available, color: Colors.blue),
            onPressed: _jumpToToday,
          ),
          IconButton(
            tooltip: "Chọn ngày",
            icon: const Icon(Icons.calendar_month, color: Colors.black54),
            onPressed: _pickDate,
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
                      onItemTap: _showHabitDetailDialog,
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
      height: 90, 
      padding: const EdgeInsets.symmetric(horizontal: 10), 
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          if (details.primaryVelocity! > 0) {
            _changeWeek(-7);
          } else if (details.primaryVelocity! < 0) {
            _changeWeek(7);
          }
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround, 
          children: List.generate(7, (index) {
            final dayName = _weekDays[index];
            final date = startOfWeek.add(Duration(days: index));
            final isSelected = date.year == _selectedDate.year && date.month == _selectedDate.month && date.day == _selectedDate.day;
            final isToday = date.year == DateTime.now().year && date.month == DateTime.now().month && date.day == DateTime.now().day;

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedDate = date;
                });
              },
              child: Container(
                width: 45, 
                color: Colors.transparent, 
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(dayName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isSelected ? Colors.blue : Colors.grey)),
                    const SizedBox(height: 8),
                    Container(
                      width: 42, height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue : (isToday ? Colors.blue.withValues(alpha: 0.1) : Colors.transparent),
                        shape: BoxShape.circle,
                        border: isToday && !isSelected ? Border.all(color: Colors.blue, width: 1.5) : null,
                      ),
                      child: Text(DateFormat('d').format(date), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : (isToday ? Colors.blue : Colors.black87))),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class HabitGroupSection extends StatefulWidget {
  final String groupName;
  final List<Habit> habits;
  final DateTime selectedDate;
  final Function(Habit) onItemTap;

  const HabitGroupSection({
    super.key, 
    required this.groupName, 
    required this.habits, 
    required this.selectedDate, 
    required this.onItemTap
  });

  @override
  State<HabitGroupSection> createState() => _HabitGroupSectionState();
}

class _HabitGroupSectionState extends State<HabitGroupSection> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 5.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.0),
        boxShadow: [
          BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5))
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
    bool isCompleted = habit.isCompletedOnDate(widget.selectedDate);
    bool showDetail = habit.targetDetails.isNotEmpty && habit.targetDetails != "Đạt được tất cả";

    return GestureDetector(
      onTap: () => widget.onItemTap(habit),
      child: Container(
        color: Colors.transparent,
        child: Row(
          children: [
            InkWell(
              onTap: () async => await HabitService.instance.toggleCheckIn(habit, widget.selectedDate),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: isCompleted ? habit.color.withValues(alpha: 0.2) : habit.color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: isCompleted ? Border.all(color: habit.color, width: 2) : null,
                ),
                child: isCompleted 
                  ? Icon(Icons.check, color: habit.color, size: 24)
                  : Center(child: Text(habit.iconCode, style: const TextStyle(fontSize: 20))),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(habit.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, decoration: isCompleted ? TextDecoration.lineThrough : null, color: isCompleted ? Colors.grey : Colors.black87)),
                  if (showDetail)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(habit.targetDetails, style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic)),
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