import 'package:flutter/material.dart';

class AdvancedDatePicker extends StatefulWidget {
  final DateTime? initialDate;
  final bool initialHasTime;
  final String initialReminder;
  final String initialRepeat;

  final Function(DateTime? date, bool hasTime, String reminder, String repeat) onApply;

  const AdvancedDatePicker({
    super.key,
    this.initialDate,
    this.initialHasTime = false,
    this.initialReminder = "Đúng giờ",
    this.initialRepeat = "Không có",
    required this.onApply,
  });

  @override
  State<AdvancedDatePicker> createState() => _AdvancedDatePickerState();
}

class _AdvancedDatePickerState extends State<AdvancedDatePicker> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _selectedTime;
  String _reminder = "Đúng giờ";
  String _repeat = "Không có";

  final List<String> _repeatOptions = [
    "Không có",
    "Hàng ngày",
    "Hàng tuần",
    "Hàng tháng",
    "Hàng năm"
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
    if (widget.initialHasTime && widget.initialDate != null) {
      _selectedTime = TimeOfDay.fromDateTime(widget.initialDate!);
    }
    _reminder = widget.initialReminder;
    _repeat = widget.initialRepeat;
  }

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _showRepeatDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: _repeatOptions.map((option) {
            return ListTile(
              title: Text(option),
              trailing: _repeat == option ? const Icon(Icons.check, color: Colors.blue) : null,
              onTap: () {
                setState(() => _repeat = option);
                Navigator.pop(context);
              },
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    DateTime finalDateTime = DateTime(
      _selectedDate.year, _selectedDate.month, _selectedDate.day,
      _selectedTime?.hour ?? 0, _selectedTime?.minute ?? 0,
    );

    return Container(
      height: MediaQuery.of(context).size.height * 0.85, 
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // 1. HEADER
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                
                // [ĐÃ SỬA] Chỉ còn 1 tab "Ngày"
                _buildTab("Ngày", true),
                
                IconButton(
                  icon: const Icon(Icons.check, color: Colors.blue), 
                  onPressed: () {
                    widget.onApply(finalDateTime, _selectedTime != null, _reminder, _repeat);
                    Navigator.pop(context);
                  }
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),

          // 2. LỊCH
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  CalendarDatePicker(
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                    onDateChanged: (date) => setState(() => _selectedDate = date),
                  ),
                  
                  const Divider(),

                  // 3. TÙY CHỌN
                  _buildOptionRow(
                    icon: Icons.access_time, 
                    label: "Thời gian", 
                    value: _selectedTime == null 
                        ? "Chưa đặt" 
                        : "${_selectedTime!.hour.toString().padLeft(2,'0')}:${_selectedTime!.minute.toString().padLeft(2,'0')}",
                    isActive: _selectedTime != null,
                    onTap: _pickTime,
                    onClear: () => setState(() => _selectedTime = null),
                  ),
                  _buildOptionRow(
                    icon: Icons.alarm, 
                    label: "Lời nhắc", 
                    value: _reminder, 
                    isActive: true, 
                    onTap: () { /* TODO: Notification logic */ },
                  ),
                  _buildOptionRow(
                    icon: Icons.cached, 
                    label: "Lặp lại", 
                    value: _repeat, 
                    isActive: _repeat != "Không có",
                    onTap: _showRepeatDialog,
                  ),
                ],
              ),
            ),
          ),

          // 4. FOOTER (RESET)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextButton(
              onPressed: () {
                setState(() {
                  _selectedDate = DateTime.now();
                  _selectedTime = null;
                  _repeat = "Không có";
                  _reminder = "Đúng giờ";
                });
              },
              child: const Text("ĐẶT LẠI", style: TextStyle(color: Colors.red, fontSize: 16)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTab(String text, bool isSelected) {
    return Column(
      children: [
        Text(text, style: TextStyle(
          color: isSelected ? Colors.blue : Colors.grey, 
          fontWeight: FontWeight.bold, fontSize: 16)
        ),
        if (isSelected) 
          Container(margin: const EdgeInsets.only(top: 4), width: 40, height: 3, color: Colors.blue)
      ],
    );
  }

  Widget _buildOptionRow({
    required IconData icon, 
    required String label, 
    required String value, 
    required bool isActive,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: isActive ? Colors.blue : Colors.grey),
            const SizedBox(width: 15),
            Text(label, style: const TextStyle(fontSize: 16)),
            const Spacer(),
            Text(value, style: TextStyle(color: isActive ? Colors.blue : Colors.grey, fontSize: 16)),
            if (isActive && onClear != null) ...[
               const SizedBox(width: 8),
               IconButton(
                 icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                 onPressed: onClear,
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
               )
            ] else ...[
               const SizedBox(width: 8),
               const Icon(Icons.chevron_right, color: Colors.grey),
            ]
          ],
        ),
      ),
    );
  }
}