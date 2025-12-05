import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import 'eisenhower_detail_page.dart';
import 'add_task_sheet.dart';
import '../../statistics/statistics_page.dart'; 

class EisenhowerPage extends StatefulWidget {
  const EisenhowerPage({super.key});

  @override
  State<EisenhowerPage> createState() => _EisenhowerPageState();
}

class _EisenhowerPageState extends State<EisenhowerPage> {
  bool _hideCompleted = false;
  // Hàm mapping từ Priority sang Quadrant
  String _getQuadrantFromPriority(int priority) {
    switch (priority) {
      case 3: return "I";   // Đỏ
      case 2: return "II";  // Cam
      case 1: return "III"; // Xanh
      default: return "IV"; // Xám
    }
  }
  
  void _showQuickAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddTaskSheet(
        quadrant: "I", // Mặc định mở lên là đỏ, nhưng quan trọng là lúc Save
        onSave: (title, priority, date, hasTime, reminder, repeat) async {
          
          // [LOGIC MỚI] Tính toán Quadrant dựa trên màu cờ (priority)
          String targetQuadrant = _getQuadrantFromPriority(priority);

          await TaskService.instance.addTask(
            title: title, 
            quadrant: targetQuadrant, // Dùng quadrant đã tính toán
            priority: priority, 
            dueDate: date,
            hasTime: hasTime,
            reminder: reminder,
            repeat: repeat,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text(
          'Ma trận Eisenhower',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 24),
        ),
        centerTitle: false,
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        actions: [
          // [MỚI] Nút mở trang Thống kê
          IconButton(
            icon: const Icon(Icons.bar_chart, color: Colors.blue),
            tooltip: "Xem thống kê",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const StatisticsPage()),
              );
            },
          ),
          
          IconButton(
            icon: Icon(
              _hideCompleted ? Icons.visibility_off : Icons.visibility,
              color: Colors.black54,
            ),
            tooltip: _hideCompleted ? "Hiện task đã xong" : "Ẩn task đã xong",
            onPressed: () {
              setState(() {
                _hideCompleted = !_hideCompleted;
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      
      floatingActionButton: SizedBox(
        height: 65.0, width: 65.0,
        child: FloatingActionButton(
          onPressed: _showQuickAddSheet,
          shape: const CircleBorder(),
          backgroundColor: const Color(0xFF2196F3),
          elevation: 4.0,
          child: const Icon(Icons.add, color: Colors.white, size: 38),
        ),
      ),
      
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                children: [
                  _buildQuadrant(context, "I", "Khẩn cấp và Quan trọng", "Ghi lại công việc \"Làm ngay lập tức\"", Colors.redAccent),
                  const SizedBox(width: 12),
                  _buildQuadrant(context, "II", "Không gấp mà quan trọng", "Ghi lại nhiệm vụ \"Dự định làm\"", Colors.orange),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                children: [
                  _buildQuadrant(context, "III", "Khẩn cấp nhưng không quan trọng", "Ghi lại công việc \"Giao cho người khác làm\"", Colors.blueAccent),
                  const SizedBox(width: 12),
                  _buildQuadrant(context, "IV", "Không cấp bách và không quan trọng", "Ghi lại các nhiệm vụ \"Làm sau\"", Colors.green),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuadrant(BuildContext context, String roman, String title, String subtitle, Color color) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EisenhowerDetailPage(
                roman: roman,
                title: title,
                subtitle: subtitle,
                themeColor: color,
              ),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 2, blurRadius: 5, offset: const Offset(0, 3)),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(roman, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Divider(height: 16, thickness: 0.5),

              // LIST PREVIEW
              Expanded(
                child: StreamBuilder<List<TaskModel>>(
                  stream: TaskService.instance.getTasksByQuadrant(roman),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                    var tasks = snapshot.data!;

                    // LOGIC ẨN/HIỆN
                    if (_hideCompleted) {
                      tasks = tasks.where((t) => !t.isCompleted).toList();
                    }

                    if (tasks.isEmpty) {
                      return Center(
                        child: Text(
                          "Không có Nhiệm vụ",
                          style: TextStyle(color: Colors.grey[400], fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        
                        String? dateString;
                        if (task.dueDate != null) {
                          dateString = "${task.dueDate!.day} tháng ${task.dueDate!.month}";
                          if (task.hasTime) {
                            dateString += ", ${DateFormat('HH:mm').format(task.dueDate!)}";
                          }
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: InkWell(
                            onTap: () async {
                              await TaskService.instance.toggleComplete(task);
                              if (mounted) setState(() {});
                            },
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2.0),
                                  child: Icon(
                                    task.isCompleted ? Icons.check_box : Icons.check_box_outline_blank,
                                    size: 18,
                                    color: task.isCompleted ? Colors.grey : color,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w400,
                                          color: task.isCompleted ? Colors.grey : Colors.black87,
                                          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                          decorationColor: Colors.grey,
                                        ),
                                      ),
                                      if (dateString != null && !task.isCompleted)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2.0),
                                          child: Text(
                                            dateString,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF5C6BC0),
                                              fontWeight: FontWeight.w500
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}