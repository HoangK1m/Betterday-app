import 'package:flutter/material.dart';
import '../../services/notification_service.dart'; // [IMPORT]
import 'package:permission_handler/permission_handler.dart';

class AdvancedDatePicker extends StatefulWidget {
  final DateTime? initialDate;
  final bool initialHasTime;
  final String initialReminder;

  final Function(DateTime? date, bool hasTime, String reminder) onApply;

  const AdvancedDatePicker({
    super.key,
    this.initialDate,
    this.initialHasTime = false,
    this.initialReminder = "Đúng giờ",
    required this.onApply,
  });

  @override
  State<AdvancedDatePicker> createState() => _AdvancedDatePickerState();
}

class _AdvancedDatePickerState extends State<AdvancedDatePicker> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _selectedTime;
  String _reminder = "Đúng giờ";

  // Danh sách tùy chọn cố định
  final Map<String, Duration> _reminderOptions = {
    "Không đặt": Duration.zero,
    "Đúng giờ": Duration.zero,
    "Trước 5 phút": const Duration(minutes: 5),
    "Trước 15 phút": const Duration(minutes: 15),
    "Trước 1 tiếng": const Duration(hours: 1),
    "Trước 1 ngày": const Duration(days: 1),
  };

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
  }

  void _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _checkPermissionAndSetReminder(String key) async {
    if (key == "Không đặt" || key == "Không") {
      setState(() => _reminder = key);
      Navigator.pop(context);
      return;
    }

    final status = await NotificationService.instance.checkPermissionStatus();
    
    if (status.isGranted) {
      setState(() => _reminder = key);
      if (mounted) Navigator.pop(context);
    } else {
      // Nếu chưa có quyền, hỏi ngay
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Cần quyền thông báo"),
            content: const Text("Để tính năng nhắc nhở hoạt động, bạn cần cấp quyền thông báo."),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx); // Đóng dialog hỏi quyền
                  await NotificationService.instance.requestPermission();
                  // Sau khi xin xong, nếu được cấp thì set giá trị
                  final newStatus = await NotificationService.instance.checkPermissionStatus();
                  if (newStatus.isGranted && mounted) {
                    setState(() => _reminder = key);
                    Navigator.pop(context); // Đóng bottom sheet
                  }
                },
                child: const Text("Cấp quyền"),
              )
            ],
          ),
        );
      }
    }
  }
  // [SỬA] Đã kết nối hàm này với UI
  void _showReminderPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Chọn thời gian nhắc", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              // Render các tùy chọn cố định
              ..._reminderOptions.keys.map((key) => ListTile(
                title: Text(key),
                trailing: _reminder == key ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () {
                  _checkPermissionAndSetReminder(key);
                },
              )).toList(),
              const Divider(),
              // Tùy chọn Tùy chỉnh
              ListTile(
                title: const Text("Tùy chỉnh..."),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                   Navigator.pop(context);
                   _showCustomReminderDialog();
                },
              )
            ],
          ),
        );
      },
    );
  }

  // [MỚI] Dialog nhập số phút tùy chỉnh
  void _showCustomReminderDialog() {
    TextEditingController customController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Nhắc trước bao lâu?"),
        content: TextField(
          controller: customController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "Nhập số phút (VD: 30)",
            suffixText: "phút",
            border: OutlineInputBorder()
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () {
              int? minutes = int.tryParse(customController.text);
              if (minutes != null && minutes > 0) {
                setState(() {
                  _reminder = "Trước $minutes phút"; // Lưu format này để TaskService parse
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Lưu"),
          )
        ],
      ),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                const Text("Chọn Ngày & Giờ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.check, color: Colors.blue), 
                  onPressed: () {
                    widget.onApply(finalDateTime, _selectedTime != null, _reminder);
                    Navigator.pop(context);
                  }
                ),
              ],
            ),
          ),
          const Divider(height: 1),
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
                  // [QUAN TRỌNG] Đã gọi _showReminderPicker
                  _buildOptionRow(
                    icon: Icons.alarm, 
                    label: "Lời nhắc", 
                    value: _reminder, 
                    isActive: true, 
                    onTap: _showReminderPicker, 
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextButton(
              onPressed: () {
                setState(() {
                  _selectedDate = DateTime.now();
                  _selectedTime = null;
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
  
  // (Giữ nguyên hàm _buildOptionRow)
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