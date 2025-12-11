import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math'; // Để random trích dẫn
import '../../../models/habit_model.dart';
import '../../../models/task_model.dart';
import '../../../services/habit_service.dart';
import '../../../services/task_service.dart';
import '../eisenhower/add_task_sheet.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({Key? key}) : super(key: key);

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  bool _isTaskExpanded = true;
  bool _isHabitExpanded = true;

  bool _hideCompleted = false;
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = {}; 
  
  List<TaskModel> _currentTasks = [];
  List<Habit> _currentHabits = [];

  // Danh sách trích dẫn động lực
  final List<String> _quotes = [
    "Hành trình vạn dặm bắt đầu từ một bước chân.",
    "Không bao giờ là quá muộn để bắt đầu.",
    "Kỷ luật là cầu nối giữa mục tiêu và thành tựu.",
    "Mỗi ngày tốt hơn 1% là đủ.",
    "Thành công là tập hợp của những nỗ lực nhỏ lặp lại mỗi ngày.",
    "Đừng để ngày hôm qua chiếm quá nhiều thời gian của ngày hôm nay.",
    "Sức khỏe là vàng, thói quen tốt là chìa khóa.",
    "Muốn đi nhanh hãy đi một mình, muốn đi xa hãy đi cùng nhau.",
    "Kiên trì là mẹ đẻ của thành công.",
    "Hãy tin rằng bạn có thể và bạn đã đi được nửa chặng đường.",
    "Thất bại chỉ là cơ hội để bắt đầu lại một cách thông minh hơn.",
    "Gieo thói quen, gặt tính cách.",
    "Đừng chờ đợi cơ hội, hãy tạo ra nó.",
    "Bạn không cần phải tuyệt vời để bắt đầu, nhưng bạn phải bắt đầu để trở nên tuyệt vời."
  ];

  // --- LOGIC PHỤ TRỢ ---
  String _getQuadrantFromPriority(int priority) {
    switch (priority) {
      case 3: return "I";
      case 2: return "II";
      case 1: return "III";
      default: return "IV";
    }
  }

  Color _getPriorityColor(int priority) {
    switch (priority) {
      case 3: return Colors.red;
      case 2: return Colors.orange;
      case 1: return Colors.blue;
      default: return Colors.grey;
    }
  }

  bool _isTaskForToday(TaskModel task) {
    if (task.dueDate == null) return false;
    final now = DateTime.now();
    return task.dueDate!.year == now.year && 
           task.dueDate!.month == now.month && 
           task.dueDate!.day == now.day;
  }

  // --- LOGIC CHỌN & XÓA ---
  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll() {
    setState(() {
      int totalItems = _currentTasks.length + _currentHabits.length;
      if (_selectedIds.length == totalItems) {
        _selectedIds.clear();
      } else {
        _selectedIds.clear();
        for (var t in _currentTasks) _selectedIds.add(t.id);
        for (var h in _currentHabits) _selectedIds.add(h.id);
      }
    });
  }

  // Chọn/Bỏ chọn tất cả TASK
  void _toggleSelectAllTasks() {
    setState(() {
      // Kiểm tra xem tất cả task đã được chọn chưa
      bool allSelected = _currentTasks.isNotEmpty && 
          _currentTasks.every((t) => _selectedIds.contains(t.id));
      
      if (allSelected) {
        // Bỏ chọn tất cả task
        for (var t in _currentTasks) _selectedIds.remove(t.id);
      } else {
        // Chọn tất cả task
        for (var t in _currentTasks) _selectedIds.add(t.id);
      }
    });
  }

  // Chọn/Bỏ chọn tất cả HABIT
  void _toggleSelectAllHabits() {
    setState(() {
      bool allSelected = _currentHabits.isNotEmpty && 
          _currentHabits.every((h) => _selectedIds.contains(h.id));
      
      if (allSelected) {
        for (var h in _currentHabits) _selectedIds.remove(h.id);
      } else {
        for (var h in _currentHabits) _selectedIds.add(h.id);
      }
    });
  }

  Future<void> _deleteSelectedItems() async {
    if (_selectedIds.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Xóa ${_selectedIds.length} mục?"),
        content: const Text("Hành động này không thể hoàn tác."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              List<String> taskIdsToDelete = [];
              List<String> habitIdsToDelete = [];

              for (var t in _currentTasks) {
                if (_selectedIds.contains(t.id)) taskIdsToDelete.add(t.id);
              }
              for (var h in _currentHabits) {
                if (_selectedIds.contains(h.id)) habitIdsToDelete.add(h.id);
              }

              if (taskIdsToDelete.isNotEmpty) {
                await TaskService.instance.deleteMultipleTasks(taskIdsToDelete);
              }
              if (habitIdsToDelete.isNotEmpty) {
                await HabitService.instance.deleteMultipleHabits(habitIdsToDelete);
              }

              if (mounted) {
                setState(() {
                  _isSelectionMode = false;
                  _selectedIds.clear();
                });
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa thành công")));
              }
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  // --- DIALOG ĐỒNG HỒ & TRÍCH DẪN ---
  void _showTimeQuoteDialog() {
    final now = DateTime.now();
    final timeStr = DateFormat('HH:mm').format(now);
    final dateStr = DateFormat('EEEE, dd/MM/yyyy', 'vi').format(now); // Cần intl hỗ trợ tiếng Việt hoặc dùng EN
    final randomQuote = _quotes[Random().nextInt(_quotes.length)];

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.access_time_filled, size: 60, color: Colors.blue),
              const SizedBox(height: 16),
              Text(timeStr, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.black87)),
              Text(dateStr, style: const TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                "\"$randomQuote\"",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.black87, height: 1.4),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                  child: const Text("Đóng", style: TextStyle(color: Colors.white)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  void _showQuickAddTask() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddTaskSheet(
        quadrant: "IV",
        initialDate: DateTime.now(), 
        onSave: (title, priority, date, hasTime, reminder, repeat) async {
          DateTime finalDate = date ?? DateTime.now();
          String targetQuadrant = _getQuadrantFromPriority(priority);
          await TaskService.instance.addTask(
            title: title,
            quadrant: targetQuadrant,
            priority: priority,
            dueDate: finalDate,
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
      appBar: _buildAppBar(),
      
      floatingActionButton: _isSelectionMode ? null : SizedBox(
        height: 65.0, width: 65.0,
        child: FloatingActionButton(
          onPressed: _showQuickAddTask,
          shape: const CircleBorder(),
          backgroundColor: Colors.blue,
          elevation: 8.0,
          child: const Icon(Icons.add, color: Colors.white, size: 38),
        ),
      ),
      
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
        child: Column(
          children: [
            // --- PHẦN 1: NHIỆM VỤ (TASKS) ---
            StreamBuilder<List<TaskModel>>(
              stream: TaskService.instance.getTasksStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                final allTasks = snapshot.data!;
                
                var todayTasks = allTasks.where((t) => _isTaskForToday(t)).toList();

                // Lọc ẩn/hiện
                if (_hideCompleted) {
                  todayTasks = todayTasks.where((t) => !t.isCompleted).toList();
                }

                todayTasks.sort((a, b) {
                  if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
                  return b.priority.compareTo(a.priority);
                });

                _currentTasks = todayTasks;

                if (todayTasks.isEmpty) return const SizedBox.shrink();

                // Checkbox Master cho Task
                bool isAllTasksSelected = _isSelectionMode && 
                    todayTasks.isNotEmpty && 
                    todayTasks.every((t) => _selectedIds.contains(t.id));

                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10.0),
                    boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Column(
                    children: [
                      // Header có checkbox master
                      Row(
                        children: [
                          if (_isSelectionMode)
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: InkWell(
                                onTap: _toggleSelectAllTasks,
                                child: Icon(
                                  isAllTasksSelected ? Icons.check_box : Icons.check_box_outline_blank,
                                  color: isAllTasksSelected ? Colors.blue : Colors.grey,
                                ),
                              ),
                            ),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _isTaskExpanded = !_isTaskExpanded),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('NHIỆM VỤ (${todayTasks.length})', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                                  Icon(_isTaskExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      
                      if (_isTaskExpanded)
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: todayTasks.length,
                          separatorBuilder: (c, i) => const Divider(height: 16, color: Colors.transparent),
                          itemBuilder: (context, index) => _buildTaskItem(todayTasks[index]),
                        ),
                    ],
                  ),
                );
              },
            ),

            // --- PHẦN 2: THÓI QUEN (HABITS) ---
            StreamBuilder<List<Habit>>(
              stream: HabitService.instance.getHabitsByDate(DateTime.now()),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                var habits = snapshot.data ?? [];
                
                // Lọc ẩn/hiện Habit đã xong
                if (_hideCompleted) {
                  // Giả sử logic check xong của Habit là trong ngày hôm nay
                  DateTime today = DateTime.now();
                  habits = habits.where((h) => !h.isCompletedOnDate(today)).toList();
                }

                _currentHabits = habits;

                if (habits.isEmpty) return const SizedBox.shrink();

                bool isAllHabitsSelected = _isSelectionMode && 
                    habits.isNotEmpty && 
                    habits.every((h) => _selectedIds.contains(h.id));

                return Container(
                  margin: const EdgeInsets.only(bottom: 80), 
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10.0),
                    boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (_isSelectionMode)
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: InkWell(
                                onTap: _toggleSelectAllHabits,
                                child: Icon(
                                  isAllHabitsSelected ? Icons.check_box : Icons.check_box_outline_blank,
                                  color: isAllHabitsSelected ? Colors.blue : Colors.grey,
                                ),
                              ),
                            ),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _isHabitExpanded = !_isHabitExpanded),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('THÓI QUEN (${habits.length})', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                                  Icon(_isHabitExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      
                      if (_isHabitExpanded)
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: habits.length,
                          itemBuilder: (context, index) {
                            return _buildHabitItem(habits[index]);
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    if (_isSelectionMode) {
      return AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: _toggleSelectionMode,
        ),
        title: Text(
          "${_selectedIds.length} đã chọn",
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(onPressed: _selectAll, child: const Text("Chọn tất cả", style: TextStyle(fontSize: 16))),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _selectedIds.isEmpty ? null : _deleteSelectedItems,
          ),
        ],
      );
    } else {
      return AppBar(
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        title: const Text('Hôm nay', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          // Nút Đồng hồ
          IconButton(
            icon: const Icon(Icons.access_time_filled_outlined, color: Colors.black54), 
            onPressed: _showTimeQuoteDialog,
          ),
          
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.black54),
              offset: const Offset(0, 50), 
              onSelected: (value) {
                if (value == 'hide') {
                  setState(() => _hideCompleted = !_hideCompleted);
                } else if (value == 'select') {
                  _toggleSelectionMode();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'hide',
                  child: Row(
                    children: [
                      Icon(_hideCompleted ? Icons.visibility_off : Icons.visibility, color: Colors.black54),
                      const SizedBox(width: 10),
                      Text(_hideCompleted ? "Hiện đã xong" : "Ẩn đã xong"),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'select',
                  child: Row(children: [Icon(Icons.check_circle_outline, color: Colors.black54), SizedBox(width: 10), Text("Chọn nhiều")]),
                ),
              ],
            ),
          ),
        ],
      );
    }
  }

  Widget _buildTaskItem(TaskModel task) {
    Color priorityColor = _getPriorityColor(task.priority);
    if (task.priority == 0) priorityColor = Colors.grey.shade400;
    bool isSelected = _selectedIds.contains(task.id);

    return InkWell(
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(task.id);
        } else {
          TaskService.instance.toggleComplete(task);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            // Checkbox Chọn nhiều
            if (_isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Icon(
                  isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: isSelected ? Colors.blue : Colors.grey,
                  size: 24,
                ),
              )
            // Checkbox Hoàn thành Task
            else
              Container(
                width: 24, height: 24,
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: task.isCompleted ? priorityColor.withOpacity(0.2) : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: priorityColor, width: 2),
                ),
                child: task.isCompleted 
                  ? Icon(Icons.check, size: 16, color: priorityColor)
                  : null,
              ),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted ? Colors.grey : Colors.black87,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                  ),
                ],
              ),
            ),
            
            if (!_isSelectionMode)
              Text(
                "Hôm nay",
                style: TextStyle(color: task.hasTime ? Colors.blue : Colors.grey, fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHabitItem(Habit habit) {
    DateTime today = DateTime.now();
    bool isCompleted = habit.isCompletedOnDate(today);
    bool isSelected = _selectedIds.contains(habit.id);

    return InkWell(
      onTap: () async {
        if (_isSelectionMode) {
          _toggleSelection(habit.id);
        } else {
          await HabitService.instance.toggleCheckIn(habit, today);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            if (_isSelectionMode)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Icon(
                  isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: isSelected ? Colors.blue : Colors.grey,
                  size: 24,
                ),
              )
            else
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: isCompleted ? habit.color.withOpacity(0.2) : habit.color.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: isCompleted ? Border.all(color: habit.color, width: 2) : null,
                ),
                child: isCompleted 
                  ? Icon(Icons.check, color: habit.color, size: 20)
                  : Center(child: Text(habit.iconCode, style: const TextStyle(fontSize: 18))),
              ),
            
            if (!_isSelectionMode) const SizedBox(width: 16),
            
            Expanded(
              child: Text(habit.title, style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w500,
                decoration: isCompleted ? TextDecoration.lineThrough : null,
                color: isCompleted ? Colors.grey : Colors.black87
              )),
            ),
            
            if (!_isSelectionMode)
              const Text("Hôm nay", style: TextStyle(color: Colors.grey, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}