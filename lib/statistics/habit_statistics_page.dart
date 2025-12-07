import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/habit_service.dart';
import '../../services/user_service.dart';
import '../../models/habit_model.dart';
import '../../models/user_model.dart';

class HabitStatisticsPage extends StatefulWidget {
  const HabitStatisticsPage({super.key});

  @override
  State<HabitStatisticsPage> createState() => _HabitStatisticsPageState();
}

class _HabitStatisticsPageState extends State<HabitStatisticsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  
  UserModel? _user;
  User? _authUser;
  List<Habit> _allHabits = [];
  bool _isAdmin = false; 
  
  int _todayCompleted = 0; 
  int _todayTotal = 0;     
  double _completionRate = 0.0; 

  // Hàm kiểm tra xem ngày 'date' có lịch cho 'habit' không
  bool _hasScheduleOnDate(Habit habit, DateTime date) {
    DateTime habitStartDate = DateTime(habit.startDate.year, habit.startDate.month, habit.startDate.day);
    DateTime checkDate = DateTime(date.year, date.month, date.day);

    // 1. Chưa đến ngày bắt đầu -> Không có lịch
    if (checkDate.isBefore(habitStartDate)) return false;

    // 2. Kiểm tra chu kỳ lặp (Cơ bản)
    bool isCycleMatch = false;
    if (habit.repeatInterval > 1) {
      int daysDiff = checkDate.difference(habitStartDate).inDays;
      if (daysDiff % habit.repeatInterval == 0) isCycleMatch = true;
    } else {
      if (habit.frequency.contains(checkDate.weekday)) isCycleMatch = true;
    }

    if (!isCycleMatch) return false; // Sai nhịp thì chắc chắn không có lịch

    // 3. [QUAN TRỌNG] Kiểm tra xem Habit đã KẾT THÚC chưa (Dựa trên targetDays)
    // Nếu targetDays > 0, ta phải đếm xem ngày checkDate là lần thực hiện thứ mấy
    if (habit.targetDays > 0) {
        int occurrencesBefore = 0;
        
        if (habit.repeatInterval > 1) {
            // Tính toán nhanh cho interval
            int daysDiff = checkDate.difference(habitStartDate).inDays;
            occurrencesBefore = (daysDiff ~/ habit.repeatInterval) + 1;
        } else {
            // Với frequency (thứ trong tuần), phải lặp để đếm chính xác
            DateTime temp = habitStartDate;
            while (!temp.isAfter(checkDate)) {
                if (habit.frequency.contains(temp.weekday)) {
                    occurrencesBefore++;
                }
                temp = temp.add(const Duration(days: 1));
            }
        }

        // Nếu lần thực hiện này vượt quá target -> Không có lịch (Đã kết thúc)
        if (occurrencesBefore > habit.targetDays) return false;
    }

    return true;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      await currentUser.reload();
      _authUser = FirebaseAuth.instance.currentUser;
      
      try {
        _user = await UserService().getUser(currentUser.uid);
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
        if (userDoc.exists && userDoc.data()?['role'] == 'admin') {
          _isAdmin = true;
        }
      } catch (e) {
        debugPrint("Lỗi User Service: $e");
      }

      _allHabits = await HabitService.instance.getAllHabits();

      if (mounted) {
        setState(() {
          _calculateStats();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Lỗi Habit Stats: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _calculateStats() {
    int completedCount = 0;
    int totalCount = 0;
    DateTime today = DateTime.now();
    DateTime todayOnly = DateTime(today.year, today.month, today.day);

    for (var habit in _allHabits) {
      if (_hasScheduleOnDate(habit, todayOnly)) {
        totalCount++;
        if (habit.isCompletedOnDate(todayOnly)) {
          completedCount++;
        }
      }
    }

    _todayCompleted = completedCount;
    _todayTotal = totalCount;
    _completionRate = totalCount == 0 ? 0 : (completedCount / totalCount);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text("Thống kê Thói quen", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildUserLevelCard(), 
            const SizedBox(height: 16),
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: _buildSummaryItem("Đã xong hôm nay", "$_todayCompleted/$_todayTotal", Icons.check_circle, Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSummaryItem("Tỷ lệ hôm nay", "${(_completionRate * 100).toStringAsFixed(0)}%", Icons.pie_chart, Colors.purple)),
                ],
              ),
            ),

            const SizedBox(height: 20),
            
            Container(
              height: 500, 
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  TabBar(
                    controller: _tabController,
                    labelColor: Colors.blue,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Colors.blue,
                    tabs: const [
                      Tab(text: "Tuần này"),
                      Tab(text: "Tháng này"),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildWeeklyView(), 
                        _buildMonthlyView(), 
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyView() {
    DateTime now = DateTime.now();
    DateTime todayOnly = DateTime(now.year, now.month, now.day);
    DateTime monday = now.subtract(Duration(days: now.weekday - 1));
    List<String> weekDays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _allHabits.length + 1, 
      itemBuilder: (context, index) {
        // Header (Giữ nguyên)
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 120),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                DateTime date = monday.add(Duration(days: i));
                DateTime dateOnly = DateTime(date.year, date.month, date.day);
                bool isToday = dateOnly.isAtSameMomentAs(todayOnly);
                return Container(
                  width: 30, height: 30,
                  decoration: isToday ? const BoxDecoration(color: Colors.blue, shape: BoxShape.circle) : null,
                  alignment: Alignment.center,
                  child: Text(weekDays[i], style: TextStyle(color: isToday ? Colors.white : Colors.grey, fontWeight: isToday ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                );
              }),
            ),
          );
        }

        final habit = _allHabits[index - 1];
        
        return Container(
          margin: const EdgeInsets.only(bottom: 15),
          child: Row(
            children: [
              // Tên Habit
              SizedBox(
                width: 120,
                child: Row(
                  children: [
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: habit.color.withValues(alpha: 0.2), shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text(habit.iconCode, style: const TextStyle(fontSize: 16)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(habit.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
              
              // Grid 7 ngày
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (dayIndex) {
                    DateTime dateToCheck = monday.add(Duration(days: dayIndex));
                    DateTime dateToCheckOnly = DateTime(dateToCheck.year, dateToCheck.month, dateToCheck.day);
                    
                    bool isDone = habit.isCompletedOnDate(dateToCheckOnly);
                    bool isPast = dateToCheckOnly.isBefore(todayOnly);
                    bool isToday = dateToCheckOnly.isAtSameMomentAs(todayOnly);
                    
                    // [QUAN TRỌNG] Kiểm tra lịch bằng hàm mới
                    bool hasSchedule = _hasScheduleOnDate(habit, dateToCheckOnly);

                    Color bgColor = Colors.transparent;
                    Widget content = const SizedBox();
                    BoxBorder? border;

                    if (hasSchedule) {
                      // Có lịch
                      if (isDone) {
                         bgColor = Colors.green; 
                         content = const Icon(Icons.check, size: 18, color: Colors.white);
                      } else {
                         if (isPast) {
                            // Quá khứ + Có lịch + Chưa làm -> Đỏ
                            bgColor = Colors.red.shade100;
                            content = const Icon(Icons.close, size: 18, color: Colors.red);
                         } else {
                            // Tương lai/Hôm nay + Có lịch + Chưa làm -> Xanh dương nhạt (Dự kiến)
                            bgColor = Colors.blue.shade50;
                         }
                      }
                    } else {
                      // Không có lịch
                      if (isPast) {
                         // Quá khứ -> Xám gạch chéo
                         bgColor = Colors.grey.shade200;
                         content = const Icon(Icons.remove, size: 12, color: Colors.grey);
                      } else {
                         // Tương lai -> Trắng
                         bgColor = Colors.white;
                         border = Border.all(color: Colors.grey.shade300);
                      }
                    }

                    if (isToday) border = Border.all(color: Colors.blue, width: 2);

                    return Container(
                      width: 30, height: 30,
                      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8), border: border),
                      child: content,
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- TAB 2: THÁNG NÀY (LOGIC MÀU SẮC CHUẨN) ---
  Widget _buildMonthlyView() {
    DateTime now = DateTime.now();
    DateTime todayOnly = DateTime(now.year, now.month, now.day);
    int daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _allHabits.length,
      itemBuilder: (context, index) {
        final habit = _allHabits[index];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Habit
            Row(
              children: [
                Text(habit.iconCode, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded( // [QUAN TRỌNG] Thêm Expanded ở đây
                  child: Text(
                    habit.title, 
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis, // Cắt bớt nếu quá dài
                    maxLines: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // Heatmap Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 10, 
                crossAxisSpacing: 4, 
                mainAxisSpacing: 4, 
                childAspectRatio: 1,
              ),
              itemCount: daysInMonth,
              itemBuilder: (context, dayIdx) {
                DateTime date = DateTime(now.year, now.month, dayIdx + 1);
                
                bool isDone = habit.isCompletedOnDate(date);
                bool isPast = date.isBefore(todayOnly);
                bool isToday = date.isAtSameMomentAs(todayOnly);
                
                // [QUAN TRỌNG] Dùng hàm chung để kiểm tra lịch
                bool hasSchedule = _hasScheduleOnDate(habit, date);

                Color color = Colors.transparent;
                Widget? child;
                BoxBorder? border;

                if (hasSchedule) {
                  if (isDone) {
                    // Có lịch + Đã làm -> Xanh lá
                    color = Colors.green; 
                  } else if (isPast) {
                    // Có lịch + Quá khứ + Chưa làm -> Đỏ (Bỏ lỡ)
                    color = Colors.red.shade100;
                    child = const Icon(Icons.close, size: 10, color: Colors.red);
                  } else {
                    // Có lịch + Tương lai/Hôm nay -> Xanh dương nhạt (Dự kiến)
                    color = Colors.blue.shade50;
                  }
                } else {
                  // Không có lịch
                  if (isPast) {
                    // Quá khứ -> Xám gạch chéo (Ngày nghỉ/Chưa bắt đầu/Đã kết thúc)
                    color = Colors.grey.shade200;
                    child = const Icon(Icons.remove, size: 10, color: Colors.grey);
                  } else {
                    // Tương lai -> Trắng (Ngày nghỉ/Đã kết thúc)
                    color = Colors.white;
                    border = Border.all(color: Colors.grey.shade200);
                  }
                }

                // Viền xanh cho ngày hôm nay
                if (isToday) {
                   border = Border.all(color: Colors.blue, width: 2);
                }

                return Tooltip(
                  message: "${dayIdx + 1}/${now.month}",
                  triggerMode: TooltipTriggerMode.tap,
                  child: Container(
                    decoration: BoxDecoration(
                      color: color, 
                      borderRadius: BorderRadius.circular(4), 
                      border: border
                    ),
                    child: child,
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }

  // ... (Widget User & Summary giữ nguyên)
  Widget _buildSummaryItem(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 10),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ]),
    );
  }

  Widget _buildUserLevelCard() {
    int points = _user?.points ?? 0;
    int level = _user?.level ?? 1;
    String displayName = _authUser?.displayName ?? "Người dùng";
    if (displayName.isEmpty) displayName = _authUser?.email?.split('@')[0] ?? "Người dùng";
    String? photoURL = _authUser?.photoURL;
    double progress = (points % 100) / 100.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF64B5F6)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(children: [
        Row(children: [
          CircleAvatar(
            radius: 28, backgroundColor: Colors.white, backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
            child: photoURL == null ? Text(displayName[0].toUpperCase(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue)) : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Dòng Tên + Badge Admin
              Row(
                children: [
                  Flexible(child: Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                  if (_isAdmin) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.verified, color: Colors.white, size: 18), // Tích trắng trên nền xanh
                  ]
                ],
              ),
              Text("Cấp độ $level", style: const TextStyle(color: Colors.white, fontSize: 14)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const Icon(Icons.stars, color: Colors.yellow, size: 20),
              const SizedBox(width: 4),
              Text("$points PTS", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ]),
          )
        ]),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text("Tiến độ", style: TextStyle(color: Colors.white70, fontSize: 12)),
          Text("${(progress * 100).toInt()}%", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation<Color>(Colors.white))),
      ]),
    );
  }
}