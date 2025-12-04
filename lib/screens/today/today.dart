import 'package:flutter/material.dart';
import '../../../models/habit_model.dart';
import '../../../services/habit_service.dart';
import '../habit/add_habit_screen.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({Key? key}) : super(key: key);

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  // [MỚI] Biến để đóng mở danh sách
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        title: const Text('Hôm nay', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.access_time_filled_outlined, color: Colors.black54), onPressed: () {}),
          IconButton(icon: const Icon(Icons.more_vert, color: Colors.black54), onPressed: () {}),
        ],
      ),
      
      floatingActionButton: SizedBox(
        height: 65.0, width: 65.0,
        child: FloatingActionButton(
          onPressed: () {
             Navigator.push(context, MaterialPageRoute(builder: (context) => const AddHabitScreen()));
          },
          shape: const CircleBorder(),
          backgroundColor: Colors.blue,
          elevation: 8.0,
          child: const Icon(Icons.add, color: Colors.white, size: 38),
        ),
      ),
      
      body: StreamBuilder<List<Habit>>(
        stream: HabitService.instance.getHabitsByDate(DateTime.now()),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Lỗi tải dữ liệu"));
          if (snapshot.connectionState == ConnectionState.waiting) {
             return const Center(child: CircularProgressIndicator());
          }

          final habits = snapshot.data ?? [];

          if (habits.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.nightlight_round, size: 100, color: Colors.blue.shade200), 
                  const SizedBox(height: 20),
                  const Text("Không có nhiệm vụ hôm nay", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text("Đã khuya rồi, nghỉ ngơi sớm nhé", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 100),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10.0),
                boxShadow: [
                  BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5)),
                ],
              ),
              child: Column(
                children: [
                  // [SỬA] Bọc trong InkWell để bấm đóng mở
                  InkWell(
                    onTap: () {
                      setState(() {
                        _isExpanded = !_isExpanded;
                      });
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('THÓI QUEN (${habits.length})', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                        // [SỬA] Đổi icon theo trạng thái
                        Icon(_isExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey, size: 20),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  // [SỬA] Ẩn hiện danh sách
                  if (_isExpanded)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: habits.length,
                      itemBuilder: (context, index) {
                        final habit = habits[index];
                        return _buildHabitItem(habit);
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHabitItem(Habit habit) {
    DateTime today = DateTime.now();
    bool isCompleted = habit.isCompletedOnDate(today);

    return GestureDetector(
      onTap: () async {
        await HabitService.instance.toggleCheckIn(habit, today);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                // [SỬA] Lấy màu của chính habit đó
                color: isCompleted ? habit.color.withValues(alpha: 0.2) : habit.color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: isCompleted ? Border.all(color: habit.color, width: 2) : null,
              ),
              child: isCompleted 
                ? Icon(Icons.check, color: habit.color, size: 20)
                // [SỬA] Text icon cũng lấy màu habit nếu chưa xong (để dễ nhìn hơn) hoặc giữ nguyên đen
                : Center(child: Text(habit.iconCode, style: const TextStyle(fontSize: 18))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(habit.title, style: TextStyle(
                fontSize: 16, 
                fontWeight: FontWeight.w500,
                decoration: isCompleted ? TextDecoration.lineThrough : null,
                color: isCompleted ? Colors.grey : Colors.black
              )),
            ),
            const Text("Hôm nay", style: TextStyle(color: Colors.grey, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}