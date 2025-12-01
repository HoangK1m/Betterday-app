import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import 'advanced_date_picker.dart';

class AddTaskSheet extends StatefulWidget {
  final String quadrant;
  final TaskModel? taskToEdit;
  final Function(String title, int priority, DateTime? date, bool hasTime, String reminder, String repeat) onSave;

  const AddTaskSheet({
    super.key,
    required this.quadrant,
    this.taskToEdit,
    required this.onSave,
  });

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  int _selectedPriority = 0;
  DateTime? _selectedDate;
  bool _hasTime = false;
  String _reminder = "Không";
  String _repeat = "Không";

  @override
  void initState() {
    super.initState();
    if (widget.taskToEdit != null) {
      final t = widget.taskToEdit!;
      _controller.text = t.title;
      _selectedPriority = t.priority;
      _selectedDate = t.dueDate;
      _hasTime = t.hasTime;
      _reminder = t.reminder;
      _repeat = t.repeat;
    } else {
      _selectedPriority = _getDefaultPriority(widget.quadrant);
    }

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _focusNode.requestFocus();
    });
  }

  int _getDefaultPriority(String quad) {
    switch (quad) {
      case "I": return 3;
      case "II": return 2;
      case "III": return 1;
      default: return 0;
    }
  }

  void _openAdvancedPicker() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AdvancedDatePicker(
        initialDate: _selectedDate,
        initialHasTime: _hasTime,
        initialReminder: _reminder,
        initialRepeat: _repeat,
        onApply: (date, hasTime, reminder, repeat) {
          setState(() {
            _selectedDate = date;
            _hasTime = hasTime;
            _reminder = reminder;
            _repeat = repeat;
          });
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) _focusNode.requestFocus();
          });
        },
      ),
    );
  }

  Color _getPriorityColor(int p) {
    switch (p) {
      case 3: return Colors.red;
      case 2: return Colors.orange;
      case 1: return Colors.blue;
      default: return Colors.grey;
    }
  }

  // [ĐÃ SỬA] Đẩy menu lên cao hơn
  void _showPriorityMenu(BuildContext context) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    
    // Lấy vị trí nút
    final Offset buttonPosition = button.localToGlobal(Offset.zero, ancestor: overlay);
    
    // Tính toán vị trí hiển thị (Đẩy lên trên nút 200px)
    final RelativeRect position = RelativeRect.fromLTRB(
      buttonPosition.dx,
      buttonPosition.dy - 200, // Trừ đi số lớn để đẩy lên trên
      buttonPosition.dx + button.size.width,
      buttonPosition.dy,
    );

    showMenu(
      context: context,
      position: position,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        _buildPriorityItem(3, "Ưu tiên cao", Colors.red),
        _buildPriorityItem(2, "Ưu tiên trung bình", Colors.orange),
        _buildPriorityItem(1, "Ưu tiên thấp", Colors.blue),
        _buildPriorityItem(0, "Không ưu tiên", Colors.grey),
      ],
    ).then((value) {
      if (value != null) setState(() => _selectedPriority = value);
    });
  }

  PopupMenuItem<int> _buildPriorityItem(int value, String text, Color color) {
    return PopupMenuItem(
      value: value,
      child: Row(children: [Icon(Icons.flag, color: color, size: 20), const SizedBox(width: 10), Text(text)]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_selectedDate != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Chip(
                  label: Text(
                    "Hạn: ${DateFormat('dd/MM/yyyy').format(_selectedDate!)}${_hasTime ? ' • ' + DateFormat('HH:mm').format(_selectedDate!) : ''}",
                    style: const TextStyle(fontSize: 12, color: Colors.blue),
                  ),
                  backgroundColor: Colors.blue.shade50,
                  deleteIcon: const Icon(Icons.close, size: 14, color: Colors.blue),
                  onDeleted: () => setState(() {
                    _selectedDate = null;
                    _hasTime = false;
                  }),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),

            TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: 3,
              minLines: 1,
              decoration: const InputDecoration(
                hintText: "Mô tả công việc...",
                border: InputBorder.none,
                hintStyle: TextStyle(fontSize: 18, color: Colors.grey),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 18),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.calendar_month_outlined, color: _selectedDate != null ? Colors.blue : Colors.grey),
                  onPressed: _openAdvancedPicker,
                ),
                
                Builder(
                  builder: (ctx) => IconButton(
                    icon: Icon(
                      _selectedPriority == 0 ? Icons.flag_outlined : Icons.flag, 
                      color: _getPriorityColor(_selectedPriority)
                    ),
                    onPressed: () => _showPriorityMenu(ctx),
                  ),
                ),
                
                const Spacer(),

                InkWell(
                  onTap: () {
                    if (_controller.text.trim().isNotEmpty) {
                      widget.onSave(
                        _controller.text.trim(), 
                        _selectedPriority, 
                        _selectedDate,
                        _hasTime,
                        _reminder,
                        _repeat
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: Container(
                    width: 40, height: 40,
                    decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                    child: Icon(
                      widget.taskToEdit != null ? Icons.check : Icons.arrow_upward,
                      color: Colors.white, size: 24
                    ),
                  ),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}