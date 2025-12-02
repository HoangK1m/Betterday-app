import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import 'add_task_sheet.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../statistics/statistics_page.dart';


class EisenhowerDetailPage extends StatefulWidget {
  final String roman; 
  final String title;
  final String subtitle;
  final Color themeColor;

  const EisenhowerDetailPage({
    super.key,
    required this.roman,
    required this.title,
    required this.subtitle,
    required this.themeColor,
  });

  @override
  State<EisenhowerDetailPage> createState() => _EisenhowerDetailPageState();
}

class _EisenhowerDetailPageState extends State<EisenhowerDetailPage> {
  bool _isSelectionMode = false;
  bool _hideCompleted = false; 
  
  final Set<String> _selectedTaskIds = {};
  final Map<String, bool> _expandedGroups = {
    "SAU ĐÓ": true,
    "KHÔNG CÓ NGÀY": true,
  };

  void _showAddTaskSheet({TaskModel? task}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddTaskSheet(
        quadrant: widget.roman,
        taskToEdit: task,
        onSave: (title, priority, date, hasTime, reminder, repeat) async {
          if (task == null) {
            await TaskService.instance.addTask(
              title: title, 
              quadrant: widget.roman, 
              priority: priority, 
              dueDate: date,
              hasTime: hasTime,
              reminder: reminder,
              repeat: repeat,
            );
          } else {
            await TaskService.instance.updateTask(
              taskId: task.id,
              title: title,
              priority: priority,
              dueDate: date,
              hasTime: hasTime,
              reminder: reminder,
              repeat: repeat,
            );
          }
        },
      ),
    );
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedTaskIds.clear();
    });
  }

  void _toggleTaskSelection(String taskId) {
    setState(() {
      if (_selectedTaskIds.contains(taskId)) {
        _selectedTaskIds.remove(taskId);
      } else {
        _selectedTaskIds.add(taskId);
      }
    });
  }

  void _deleteSelectedTasks() async {
    if (_selectedTaskIds.isEmpty) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Xóa ${_selectedTaskIds.length} nhiệm vụ?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await TaskService.instance.deleteMultipleTasks(_selectedTaskIds.toList());
              setState(() {
                _isSelectionMode = false;
                _selectedTaskIds.clear();
              });
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  // Hàm xác nhận xóa tất cả (Dành cho menu 3 chấm)
  void _confirmDeleteAll() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xóa tất cả?"),
        content: const Text("Tất cả nhiệm vụ trong mục này sẽ bị xóa vĩnh viễn."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await TaskService.instance.deleteAllInQuadrant(widget.roman);
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _selectAll(List<TaskModel> allTasks) {
    setState(() {
      if (_selectedTaskIds.length == allTasks.length) {
        _selectedTaskIds.clear();
      } else {
        _selectedTaskIds.addAll(allTasks.map((e) => e.id));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TaskModel>>(
      stream: TaskService.instance.getTasksByQuadrant(widget.roman),
      builder: (context, snapshot) {
        final allTasks = snapshot.data ?? [];

        if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        
        var displayTasks = allTasks;
        if (_hideCompleted) {
          displayTasks = allTasks.where((t) => !t.isCompleted).toList();
        }

        if (allTasks.isEmpty) {
           return Scaffold(
             appBar: _buildAppBar(),
             body: _buildEmptyState(),
             floatingActionButton: _buildFAB(),
           );
        }

        List<TaskModel> noDateTasks = [];
        List<TaskModel> futureTasks = [];
        for (var task in displayTasks) {
          if (task.dueDate == null) noDateTasks.add(task);
          else futureTasks.add(task);
        }
        futureTasks.sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F7),
          appBar: _buildAppBar(),
          
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (futureTasks.isNotEmpty)
                _buildGroupSection("SAU ĐÓ", futureTasks),
              
              if (noDateTasks.isNotEmpty)
                _buildGroupSection("KHÔNG CÓ NGÀY", noDateTasks),
            ],
          ),

          bottomNavigationBar: _isSelectionMode 
            ? Container(
                height: 60,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => _selectAll(displayTasks),
                      child: const Text("Chọn tất cả", style: TextStyle(fontSize: 16)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.black54),
                      onPressed: _selectedTaskIds.isEmpty ? null : _deleteSelectedTasks,
                    ),
                  ],
                ),
              )
            : null,

          floatingActionButton: _buildFAB(),
        );
      }
    );
  }

    PreferredSizeWidget _buildAppBar() {
  return AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    leading: IconButton(
      icon: Icon(_isSelectionMode ? Icons.close : Icons.arrow_back, color: Colors.black),
      onPressed: () {
        if (_isSelectionMode) {
          setState(() {
            _isSelectionMode = false;
            _selectedTaskIds.clear();
          });
        } else {
          Navigator.pop(context);
        }
      },
    ),
    title: Text(
      _isSelectionMode
          ? "${_selectedTaskIds.length} đã được chọn"
          : widget.title,
      style: TextStyle(
        color: Colors.black,
        fontSize: _isSelectionMode ? 20 : 22,
        fontWeight: FontWeight.bold,
      ),
    ),
    actions: [
      IconButton(
        icon: const Icon(Icons.bar_chart, color: Colors.blue),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const StatisticsPage()),
          );
        },
      ),
      // 👉 Hiển thị điểm & cấp độ
      FutureBuilder<UserModel?>(
        future: UserService().getUser(FirebaseAuth.instance.currentUser!.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox();
          final user = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Điểm: ${user.points}", style: const TextStyle(fontSize: 14, color: Colors.black)),
                Text("Cấp: ${user.level}", style: const TextStyle(fontSize: 14, color: Colors.blue)),
                SizedBox(
                  width: 60,
                  child: LinearProgressIndicator(
                    value: (user.points % 100) / 100,
                    backgroundColor: Colors.grey.shade300,
                    color: Colors.blue,
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          );
        },
      ),

      if (!_isSelectionMode)
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.black),
          onSelected: (value) async {
            if (value == 'hide') {
              setState(() => _hideCompleted = !_hideCompleted);
            } else if (value == 'select') {
              _toggleSelectionMode();
            } else if (value == 'select_all_mark') {
              await TaskService.instance.markAllCompleted(widget.roman);
            } else if (value == 'delete_all') {
              _confirmDeleteAll();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'hide',
              child: Row(
                children: [
                  Icon(_hideCompleted ? Icons.visibility_off : Icons.visibility, color: Colors.black54),
                  const SizedBox(width: 10),
                  Text(_hideCompleted ? "Hiện task đã xong" : "Ẩn task đã xong"),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'select',
              child: Row(children: [
                Icon(Icons.check_circle_outline, color: Colors.black54),
                SizedBox(width: 10),
                Text("Chọn nhiệm vụ")
              ]),
            ),
            const PopupMenuItem(
              value: 'select_all_mark',
              child: Row(
                children: [
                  Icon(Icons.done_all, color: Colors.blue),
                  SizedBox(width: 10),
                  Text("Hoàn thành tất cả"),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete_all',
              child: Row(
                children: [
                  Icon(Icons.delete_sweep, color: Colors.red),
                  SizedBox(width: 10),
                  Text("Xóa tất cả task"),
                ],
              ),
            ),
          ],
        ),
    ],
  );
}


  Widget? _buildFAB() {
    if (_isSelectionMode) return null;
    return SizedBox(
      height: 65, width: 65,
      child: FloatingActionButton(
        onPressed: () => _showAddTaskSheet(),
        backgroundColor: const Color(0xFF2196F3),
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 38),
      ),
    );
  }

  Widget _buildGroupSection(String title, List<TaskModel> tasks) {
    bool isExpanded = _expandedGroups[title] ?? true;
    bool isAllGroupSelected = tasks.every((t) => _selectedTaskIds.contains(t.id));

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _isSelectionMode ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5, offset: const Offset(0, 2))],
        border: _isSelectionMode ? Border.all(color: Colors.grey.shade200) : null,
      ),
      child: Column(
        children: [
          // HEADER (NẰM TRONG KHUNG)
          InkWell(
            onTap: () {
              if (!_isSelectionMode) {
                setState(() {
                  _expandedGroups[title] = !isExpanded;
                });
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  if (_isSelectionMode)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (isAllGroupSelected) {
                              for (var t in tasks) _selectedTaskIds.remove(t.id);
                            } else {
                              for (var t in tasks) _selectedTaskIds.add(t.id);
                            }
                          });
                        },
                        child: Icon(
                          isAllGroupSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                          color: isAllGroupSelected ? Colors.blue : Colors.grey,
                        ),
                      ),
                    ),

                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54, fontSize: 14)),
                  
                  const Spacer(),
                  
                  Text("${tasks.length}", style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  
                  const SizedBox(width: 8),
                  
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
                    color: Colors.grey,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // DANH SÁCH TASK
          if (isExpanded)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: tasks.length,
              separatorBuilder: (c, i) => const Divider(height: 1, indent: 50, color: Colors.black12),
              itemBuilder: (context, index) => _buildTaskItem(tasks[index]),
            ),
          
          if (isExpanded) const SizedBox(height: 6),
        ],
      ),
    );
  }

 Widget _buildTaskItem(TaskModel task) {
  Color priorityColor = _getPriorityColor(task.priority);
  String dateStr = "";
  if (task.dueDate != null) {
    dateStr = "${task.dueDate!.day} tháng ${task.dueDate!.month}";
    if (task.hasTime) {
      dateStr += ", ${DateFormat('HH:mm').format(task.dueDate!)}";
    }
  }

  bool isSelected = _selectedTaskIds.contains(task.id);

  return InkWell(
    onTap: () {
      if (_isSelectionMode) {
        _toggleTaskSelection(task.id);
      } else {
        _showAddTaskSheet(task: task);
      }
    },
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Checkbox hoặc icon chọn
          if (_isSelectionMode)
            Padding(
              padding: const EdgeInsets.only(right: 8.0, top: 2),
              child: Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: isSelected ? Colors.orange : Colors.grey,
                size: 24,
              ),
            )
          else
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: task.isCompleted,
                activeColor: Colors.blue,
                side: BorderSide(
                  color: priorityColor == Colors.transparent ? Colors.grey : priorityColor,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                onChanged: (val) async {
                  await TaskService.instance.toggleComplete(task);

                  // Nếu nhiệm vụ vừa được hoàn thành → cộng điểm theo mức độ ưu tiên
                  if (val == true) {
                    final userId = FirebaseAuth.instance.currentUser?.uid;
                    if (userId != null) {
                      int points = 0;
                      switch (task.priority) {
                        case 3: points = 100; break; // Quan trọng nhất
                        case 2: points = 50; break;  // Trung bình
                        case 1: points = 20; break;  // Ít quan trọng
                        default: points = 10;       // Mặc định
                      }
                      await UserService().updatePoints(userId, points);
                    }
                  }
                  setState(() {}); // refresh lại UI
                },
              ),
            ),

          const SizedBox(width: 12),

          // Nội dung nhiệm vụ
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                    color: task.isCompleted ? Colors.grey : Colors.black87,
                  ),
                ),
                if (dateStr.isNotEmpty || task.repeat != "Không")
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        if (dateStr.isNotEmpty)
                          Text(
                            dateStr,
                            style: TextStyle(
                              color: task.hasTime ? const Color(0xFF5C6BC0) : Colors.redAccent,
                              fontSize: 13,
                            ),
                          ),
                        if (task.repeat != "Không") ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.repeat, size: 12, color: Colors.grey),
                        ]
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Nút edit
          if (!_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.edit, size: 18, color: Colors.grey),
              onPressed: () => _showAddTaskSheet(task: task),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    ),
  );
}



  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: BorderRadius.circular(200)),
            child: Icon(Icons.assignment_outlined, size: 80, color: Colors.blue.shade200),
          ),
          const SizedBox(height: 30),
          const Text("Không có nhiệm vụ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text(widget.subtitle, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        ],
      ),
    );
  }

  Color _getPriorityColor(int p) {
    switch (p) {
      case 3: return Colors.red;
      case 2: return Colors.orange;
      case 1: return Colors.blue;
      default: return Colors.transparent;
    }
  }
}