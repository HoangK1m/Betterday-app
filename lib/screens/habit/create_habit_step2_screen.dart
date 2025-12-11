import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../services/habit_service.dart';
import '../../../services/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';
class CreateHabitStep2Screen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String iconCode;
  final int colorValue;
  // [MỚI] Nhận dữ liệu gợi ý
  final String? suggestedTime; // "HH:mm"
  final int? suggestedTargetDays;

  const CreateHabitStep2Screen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.iconCode,
    required this.colorValue,
    this.suggestedTime,
    this.suggestedTargetDays,
  });

  @override
  State<CreateHabitStep2Screen> createState() => _CreateHabitStep2ScreenState();
}

class _CreateHabitStep2ScreenState extends State<CreateHabitStep2Screen> {
  List<String> _groups = ["Sáng", "Trưa", "Chiều", "Tối", "Khác"];
  String _selectedGroup = "Khác";

  bool _isDailyMode = true; 
  List<int> _selectedWeekdays = [1, 2, 3, 4, 5, 6, 7]; 
  int _intervalValue = 2;
  
  int _targetDays = 0; 
  final List<int> _defaultTargetOptions = [0, 1, 7, 21, 30, 90, 365]; 

  DateTime _startDate = DateTime.now();
  final TextEditingController _targetDetailController = TextEditingController(text: "Đạt được tất cả");

  // [MỚI] Biến lưu giờ nhắc nhở
  TimeOfDay? _reminderTime;
  bool _isSaving = false;
  @override
  void initState() {
    super.initState();
    
    // [MỚI] Điền sẵn Số ngày mục tiêu từ AI
    if (widget.suggestedTargetDays != null) {
      _targetDays = widget.suggestedTargetDays!;
    } else {
      _targetDays = 21; // Mặc định nếu không có AI
    }

    // [MỚI] Điền sẵn Giờ nhắc nhở từ AI
    if (widget.suggestedTime != null) {
      try {
        final parts = widget.suggestedTime!.split(':');
        if (parts.length == 2) {
          _reminderTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
          
          // Tự động chọn nhóm dựa trên giờ
          int h = _reminderTime!.hour;
          if (h >= 5 && h < 11) _selectedGroup = "Sáng";
          else if (h >= 11 && h < 14) _selectedGroup = "Trưa";
          else if (h >= 14 && h < 18) _selectedGroup = "Chiều";
          else _selectedGroup = "Tối";
        }
      } catch (e) {
        debugPrint("Lỗi parse giờ AI: $e");
      }
    }
  }

  String _getDayName(int dayIndex) {
    switch (dayIndex) {
      case 1: return "T2";
      case 2: return "T3";
      case 3: return "T4";
      case 4: return "T5";
      case 5: return "T6";
      case 6: return "T7";
      case 7: return "CN";
      default: return "";
    }
  }

  void _addNewGroup() {
    TextEditingController groupController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Thêm nhóm mới"),
        content: TextField(
          controller: groupController,
          decoration: const InputDecoration(hintText: "Ví dụ: Đọc sách, Gym..."),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () {
              if (groupController.text.isNotEmpty) {
                setState(() {
                  _groups.add(groupController.text);
                  _selectedGroup = groupController.text;
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Thêm"),
          )
        ],
      ),
    );
  }

  void _showCustomTargetDialog() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Nhập mục tiêu"),
        content: TextField(
          controller: _targetDetailController,
          decoration: const InputDecoration(hintText: "VD: Uống 3 cốc, Trước 23h..."),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Xong")),
        ],
      ),
    );
    setState(() {});
  }

  void _showCustomDayInputDialog() {
    TextEditingController customDayController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Số ngày tùy chỉnh"),
        content: TextField(
          controller: customDayController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: "Nhập số ngày (VD: 45)", suffixText: "ngày"),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () {
              int? val = int.tryParse(customDayController.text);
              if (val != null && val > 0) {
                setState(() => _targetDays = val);
              }
              Navigator.pop(context);
            },
            child: const Text("Lưu"),
          ),
        ],
      ),
    );
  }

  // [MỚI] Hàm chọn giờ
  Future<void> _pickTime() async {
    // 1. Kiểm tra quyền trước
    final status = await NotificationService.instance.checkPermissionStatus();
    
    if (!status.isGranted) {
      if (!mounted) return; // [SỬA] Check mounted trước khi showDialog

      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Bật thông báo?"),
          content: const Text("Để nhận lời nhắc thói quen, bạn cần cấp quyền thông báo."),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Để sau")),
            ElevatedButton(onPressed: () async {
              Navigator.pop(ctx, false); // Đóng dialog trước
              await NotificationService.instance.requestPermission();
              // Check lại
              final newStatus = await NotificationService.instance.checkPermissionStatus();
              // [SỬA] Trả về true nếu user đã cấp quyền
              if (newStatus.isGranted && mounted) {
                 // Ở đây không cần pop nữa vì dialog đã đóng ở trên rồi
                 // Chỉ cần set flag để biết là đã có quyền
              }
            }, child: const Text("Cấp quyền"))
          ],
        )
      ) ?? false;
    }

    if (!mounted) return; // [SỬA] Check mounted

    // 2. Hiện TimePicker
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    
    if (picked != null && mounted) {
      setState(() {
        _reminderTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    List<int> displayOptions = List.from(_defaultTargetOptions);
    if (!displayOptions.contains(_targetDays)) {
      displayOptions.add(_targetDays);
      displayOptions.sort();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text("Thói quen mới", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- KHUNG TẦN SỐ (Giữ nguyên) ---
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Tần số", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      _buildFreqTab("HÀNG NGÀY", _isDailyMode, () => setState(() => _isDailyMode = true)),
                      const SizedBox(width: 20),
                      _buildFreqTab("KHOẢNG THỜI GIAN", !_isDailyMode, () => setState(() => _isDailyMode = false)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _isDailyMode 
                  ? Row( 
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (index) {
                        int dayVal = index + 1;
                        bool isSelected = _selectedWeekdays.contains(dayVal);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                if (_selectedWeekdays.length > 1) _selectedWeekdays.remove(dayVal);
                              } else {
                                _selectedWeekdays.add(dayVal);
                              }
                            });
                          },
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: isSelected ? Colors.blue : Colors.grey.shade100,
                            child: Text(_getDayName(dayVal), style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontSize: 13, fontWeight: FontWeight.bold)),
                          ),
                        );
                      }),
                    )
                  : SizedBox(
                      height: 150,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Mỗi", style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 60,
                            child: CupertinoPicker(
                              itemExtent: 40,
                              scrollController: FixedExtentScrollController(initialItem: _intervalValue - 2),
                              onSelectedItemChanged: (index) {
                                setState(() {
                                  _intervalValue = index + 2; 
                                });
                              },
                              children: List.generate(29, (index) => Center(child: Text("${index + 2}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)))),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text("ngày", style: TextStyle(fontSize: 18)),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // --- CÀI ĐẶT MỤC TIÊU & NGÀY (Giữ nguyên) ---
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  ListTile(
                    title: const Text("Mục tiêu chi tiết", style: TextStyle(fontSize: 16)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: Text(
                            (_targetDetailController.text.isEmpty || _targetDetailController.text == "Đạt được tất cả") ? "Đạt được tất cả" : _targetDetailController.text,
                            style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(Icons.edit, size: 16, color: Colors.blue),
                      ],
                    ),
                    onTap: _showCustomTargetDialog,
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    title: const Text("Ngày bắt đầu", style: TextStyle(fontSize: 16)),
                    trailing: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context, initialDate: _startDate, firstDate: DateTime(2023), lastDate: DateTime(2030),
                        );
                        if (picked != null) setState(() => _startDate = picked);
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(DateFormat('dd/MM/yyyy').format(_startDate), style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(width: 5),
                          const Icon(Icons.calendar_today, size: 16, color: Colors.blue),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    title: const Text("Số ngày thực hiện", style: TextStyle(fontSize: 16)),
                    subtitle: const Text("Tổng số ngày cần làm", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _targetDays,
                        items: [
                          ...displayOptions.map((e) {
                            String label = e == 0 ? "Mãi mãi" : "$e ngày";
                            return DropdownMenuItem(value: e, child: Text(label, style: const TextStyle(color: Colors.blue, fontSize: 16)));
                          }),
                          const DropdownMenuItem(value: -1, child: Text("Tùy chỉnh...", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16))),
                        ],
                        onChanged: (val) {
                          if (val == -1) _showCustomDayInputDialog();
                          else setState(() => _targetDays = val!);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // --- PHÂN NHÓM ---
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Phân nhóm thuộc về", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 10, runSpacing: 10,
                    children: [
                      ..._groups.map((group) {
                        bool isSelected = _selectedGroup == group;
                        return ChoiceChip(
                          label: Text(group), selected: isSelected,
                          onSelected: (selected) { if (selected) setState(() => _selectedGroup = group); },
                          selectedColor: Colors.blue,
                          labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                          backgroundColor: Colors.grey.shade100, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                        );
                      }),
                      GestureDetector(
                        onTap: _addNewGroup,
                        child: Container(
                          padding: const EdgeInsets.all(8), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.grey)),
                          child: const Icon(Icons.add, size: 20, color: Colors.grey),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),

            const SizedBox(height: 20),

            // --- [MỚI] LỜI NHẮC (REMINDER) ---
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Lời nhắc", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  
                  // Nếu chưa chọn giờ -> Hiện nút + Thêm
                  if (_reminderTime == null)
                    InkWell(
                      onTap: _pickTime,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add, color: Colors.blue),
                          const SizedBox(width: 8),
                          const Text("Thêm", style: TextStyle(color: Colors.blue, fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  // Nếu đã chọn -> Hiện Chip giờ
                  else
                    InputChip(
                      label: Text(
                        "${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                      ),
                      backgroundColor: Colors.blue.shade50,
                      deleteIcon: const Icon(Icons.close, size: 18, color: Colors.blue),
                      onDeleted: () {
                        setState(() => _reminderTime = null);
                      },
                      onPressed: _pickTime, // Bấm vào để sửa giờ
                    ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // NÚT LƯU
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isSaving ? null : () async {
                  setState(() => _isSaving = true);
                  List<int> finalFrequency = _isDailyMode ? _selectedWeekdays : [];
                  int finalInterval = _isDailyMode ? 1 : _intervalValue;
                  
                  await HabitService.instance.addHabit(
                    title: widget.title,
                    description: widget.subtitle,
                    iconCode: widget.iconCode,
                    colorValue: widget.colorValue,
                    group: _selectedGroup,
                    startDate: _startDate,
                    targetDays: _targetDays,
                    frequency: finalFrequency,
                    repeatInterval: finalInterval,
                    targetDetails: _targetDetailController.text,
                    // Lưu ý: Hiện tại chưa lưu _reminderTime vào Firebase do Model chưa có
                    // Bạn có thể mở rộng Model sau nếu cần tính năng thông báo
                    reminderTime: _reminderTime,
                  );

                  if (context.mounted) {
                     Navigator.of(context).popUntil((route) => route.isFirst);
                     ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(content: Text("Đã tạo thói quen thành công!"), backgroundColor: Colors.green),
                     );
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                child: const Text("Lưu", style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildFreqTab(String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Text(text, style: TextStyle(
            color: isSelected ? Colors.blue : Colors.grey, 
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
          )),
          if (isSelected) 
            Container(margin: const EdgeInsets.only(top: 4), width: 40, height: 3, color: Colors.blue)
        ],
      ),
    );
  }
}