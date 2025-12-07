import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/task_service.dart';
import '../../services/user_service.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  
  UserModel? _user;
  User? _authUser;
  List<TaskModel> _allTasks = [];
  
  int _totalTasks = 0;
  int _totalCompleted = 0;
  double _completionRate = 0.0;
  
  Map<String, int> _matrixStats = {"I": 0, "II": 0, "III": 0, "IV": 0};
  Map<int, int> _weeklyStats = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0}; 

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
        // [QUAN TRỌNG] Lấy user mới nhất để cập nhật điểm
        _user = await UserService().getUser(currentUser.uid);
      } catch (e) {
        debugPrint("⚠️ Lỗi load User Service: $e");
      }

      _allTasks = await TaskService.instance.getAllTasksOnce(userId: currentUser.uid);

      if (mounted) {
        setState(() {
          _calculateStats();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("❌ Lỗi Statistics: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _calculateStats() {
    int completedCount = 0;
    _matrixStats = {"I": 0, "II": 0, "III": 0, "IV": 0};
    _weeklyStats = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};

    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime monday = today.subtract(Duration(days: now.weekday - 1));
    DateTime nextMonday = monday.add(const Duration(days: 7));

    for (var task in _allTasks) {
      if (task.isCompleted) {
        completedCount++;
        
        if (_matrixStats.containsKey(task.quadrant)) {
          _matrixStats[task.quadrant] = (_matrixStats[task.quadrant] ?? 0) + 1;
        }

        DateTime dateToCheck = task.completedAt ?? task.dueDate ?? task.createdAt; 
        
        if (dateToCheck.isAfter(monday.subtract(const Duration(seconds: 1))) && 
            dateToCheck.isBefore(nextMonday)) {
          int index = dateToCheck.weekday - 1; 
          if (index >= 0 && index <= 6) {
             _weeklyStats[index] = (_weeklyStats[index] ?? 0) + 1;
          }
        }
      }
    }

    _totalTasks = _allTasks.length;
    _totalCompleted = completedCount;
    _completionRate = _totalTasks == 0 ? 0 : (_totalCompleted / _totalTasks);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(backgroundColor: Color(0xFFF5F5F7), body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text("Thống kê ma trận", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildUserLevelCard(), // Thẻ User
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: _buildSummaryItem("Đã xong", "$_totalCompleted/$_totalTasks", Icons.check_circle, Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSummaryItem("Tỷ lệ", "${(_completionRate * 100).toStringAsFixed(0)}%", Icons.pie_chart, Colors.orange)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 400,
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
                      Tab(text: "Phân bổ"),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildWeeklyChart(),
                        _buildMatrixPieChart(),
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

  // --- WIDGET USER CARD (Sửa lại hiển thị %) ---
  Widget _buildUserLevelCard() {
    // 1. Dữ liệu
    int totalPoints = _user?.points ?? 0;
    
    // Cấp độ = (Tổng điểm / 100) + 1
    int level = (totalPoints ~/ 100) + 1;
    
    // Điểm ở cấp hiện tại (Ví dụ 136 -> 36)
    int currentPoints = totalPoints % 100;
    
    // Phần trăm tiến độ (Ví dụ 36 -> 0.36)
    double progress = currentPoints / 100.0;

    String displayName = _authUser?.displayName ?? "";
    if (displayName.isEmpty) {
      String email = _authUser?.email ?? "";
      if (email.isNotEmpty) displayName = email.split('@')[0];
      else displayName = _user?.name ?? "Người dùng";
    }
    String? photoURL = _authUser?.photoURL;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF64B5F6)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
                child: photoURL == null
                    ? Text(
                        displayName.isNotEmpty ? displayName[0].toUpperCase() : "U",
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName, 
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text("Cấp độ $level", style: const TextStyle(color: Colors.white, fontSize: 14)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    const Icon(Icons.stars, color: Colors.yellow, size: 20),
                    const SizedBox(width: 4),
                    // [HIỂN THỊ ĐIỂM TỔNG TÍCH LŨY]
                    Text("$totalPoints PTS", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Tiến độ", style: TextStyle(color: Colors.white70, fontSize: 12)),
                  // [HIỂN THỊ PHẦN TRĂM] (Ví dụ: 36%)
                  Text("${(progress * 100).toInt()}%", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  // ... (Phần dưới giữ nguyên) ...
  Widget _buildSummaryItem(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    List<String> days = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"];
    
    // Tìm giá trị cao nhất trong tuần để set maxY cho đẹp
    int maxVal = 0;
    _weeklyStats.forEach((k, v) { 
      if (v > maxVal) maxVal = v; 
    });
    
    // Nếu maxVal = 0 thì set mặc định là 5 để biểu đồ không bị bẹp
    // Cộng thêm 1 khoảng đệm (padding) phía trên để cột không chạm nóc
    double maxY = (maxVal == 0 ? 5 : maxVal + 1).toDouble(); 

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 10), // Thêm padding trên để thoáng
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => Colors.blueAccent,
              tooltipRoundedRadius: 8,
              tooltipPadding: const EdgeInsets.all(8),
              tooltipMargin: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${days[group.x.toInt()]}\n',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  children: <TextSpan>[
                    TextSpan(
                      text: (rod.toY.toInt()).toString(),
                      style: const TextStyle(
                        color: Colors.yellow,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      days[value.toInt()],
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontWeight: FontWeight.bold
                      ),
                    ),
                  );
                },
                reservedSize: 30,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30, // Tăng reservedSize để số không bị cắt
                interval: 1, // [QUAN TRỌNG] Chỉ hiện số nguyên: 0, 1, 2...
                getTitlesWidget: (value, meta) {
                  // Chỉ hiện số nguyên, bỏ các số lẻ .5
                  if (value % 1 == 0) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      textAlign: TextAlign.center,
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1, // Kẻ dòng ngang theo từng đơn vị số nguyên
            getDrawingHorizontalLine: (value) => FlLine(
              color: Colors.grey.shade200,
              strokeWidth: 1,
              dashArray: [5, 5], // Nét đứt cho đẹp
            ),
          ),
          barGroups: List.generate(7, (index) {
            final yValue = (_weeklyStats[index] ?? 0).toDouble();
            final isZero = yValue == 0;
            
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: yValue,
                  // Nếu giá trị > 0 thì màu Xanh, nếu = 0 thì hiện 1 chút màu xám nhạt để user biết vị trí
                  color: isZero ? Colors.transparent : const Color(0xFF2196F3),
                  width: 18, // Cột to hơn chút
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY, 
                    color: Colors.grey.shade50, // Màu nền cột mờ mờ phía sau
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildMatrixPieChart() {
    int total = _matrixStats.values.fold(0, (a, b) => a + b);
    if (total == 0) return const Center(child: Text("Chưa có dữ liệu hoàn thành", style: TextStyle(color: Colors.grey)));

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              sections: _matrixStats.entries.map((e) {
                Color color;
                switch (e.key) {
                  case "I": color = Colors.redAccent; break;
                  case "II": color = Colors.orange; break;
                  case "III": color = Colors.blueAccent; break;
                  default: color = Colors.green;
                }
                return PieChartSectionData(
                  color: color,
                  value: e.value.toDouble(),
                  title: '${((e.value / total) * 100).toInt()}%',
                  radius: 50,
                  titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLegendItem(Colors.redAccent, "Khẩn cấp và Quan trọng (I)"),
              _buildLegendItem(Colors.orange, "Không gấp mà quan trọng (II)"),
              _buildLegendItem(Colors.blueAccent, "Khẩn cấp nhưng không quan trọng (III)"),
              _buildLegendItem(Colors.green, "Không cấp bách và không quan trọng (IV)"),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.black54))),
        ],
      ),
    );
  }
}