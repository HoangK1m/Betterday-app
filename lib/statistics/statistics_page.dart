import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/task_service.dart';
import '../../models/task_model.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  /// 👉 Hàm lấy tất cả task từ TaskService, lọc theo userId hiện tại
  Future<List<TaskModel>> _getTasks() async {
    final userId = TaskService.instance.currentUserId; // lấy uid từ FirebaseAuth
    return TaskService.instance.getAllTasksOnce(userId: userId);
  }

  Future<Map<String, int>> _getCompletedTasksByDay() async {
    final tasks = await _getTasks();
    Map<String, int> stats = {};
    for (var task in tasks) {
      if (task.isCompleted && task.dueDate != null) {
        String day = "${task.dueDate!.day}/${task.dueDate!.month}";
        stats[day] = (stats[day] ?? 0) + 1;
      }
    }
    return stats;
  }

  Future<Map<String, int>> _getCompletedTasksByQuadrant() async {
    final tasks = await _getTasks();
    Map<String, int> stats = {"I": 0, "II": 0, "III": 0, "IV": 0};
    for (var task in tasks) {
      if (task.isCompleted) {
        stats[task.quadrant] = (stats[task.quadrant] ?? 0) + 1;
      }
    }
    return stats;
  }

  Future<Map<String, int>> _getCompletedTasksByMonth() async {
    final tasks = await _getTasks();
    Map<String, int> stats = {};
    for (var task in tasks) {
      if (task.isCompleted && task.dueDate != null) {
        String month = "${task.dueDate!.month}/${task.dueDate!.year}";
        stats[month] = (stats[month] ?? 0) + 1;
      }
    }
    return stats;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Thống kê hiệu suất"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart), text: "Theo ngày"),
            Tab(icon: Icon(Icons.pie_chart), text: "Theo ma trận"),
            Tab(icon: Icon(Icons.show_chart), text: "Theo tháng"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 👉 Tab 1: BarChart theo ngày
          FutureBuilder<Map<String, int>>(
            future: _getCompletedTasksByDay(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final stats = snapshot.data!;
              if (stats.isEmpty) {
                return const Center(child: Text("Chưa có nhiệm vụ nào hoàn thành"));
              }
              final days = stats.keys.toList();
              final values = stats.values.toList();
              return Padding(
                padding: const EdgeInsets.all(16),
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() < days.length) {
                              return Text(days[value.toInt()],
                                  style: const TextStyle(fontSize: 10));
                            }
                            return const Text("");
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(values.length, (i) {
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: values[i].toDouble(),
                            color: Colors.blue,
                            width: 16,
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              );
            },
          ),

          // 👉 Tab 2: PieChart theo ma trận Eisenhower
          FutureBuilder<Map<String, int>>(
            future: _getCompletedTasksByQuadrant(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final stats = snapshot.data!;
              final total = stats.values.fold(0, (a, b) => a + b);
              if (total == 0) {
                return const Center(child: Text("Chưa có nhiệm vụ nào hoàn thành"));
              }
              return Padding(
                padding: const EdgeInsets.all(16),
                child: PieChart(
                  PieChartData(
                    sections: stats.entries.map((entry) {
                      final color = {
                        "I": Colors.red,
                        "II": Colors.green,
                        "III": Colors.orange,
                        "IV": Colors.blue,
                      }[entry.key]!;
                      return PieChartSectionData(
                        value: entry.value.toDouble(),
                        title: "${entry.key}\n${entry.value}",
                        color: color,
                        radius: 60,
                        titleStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      );
                    }).toList(),
                  ),
                ),
              );
            },
          ),

          // 👉 Tab 3: LineChart theo tháng
          FutureBuilder<Map<String, int>>(
            future: _getCompletedTasksByMonth(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final stats = snapshot.data!;
              if (stats.isEmpty) {
                return const Center(child: Text("Chưa có nhiệm vụ nào hoàn thành"));
              }
              final months = stats.keys.toList();
              final values = stats.values.toList();
              return Padding(
                padding: const EdgeInsets.all(16),
                child: LineChart(
                  LineChartData(
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() < months.length) {
                              return Text(months[value.toInt()],
                                  style: const TextStyle(fontSize: 10));
                            }
                            return const Text("");
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: List.generate(values.length,
                            (i) => FlSpot(i.toDouble(), values[i].toDouble())),
                        isCurved: true,
                        color: Colors.purple,
                        barWidth: 3,
                        dotData: FlDotData(show: true),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
