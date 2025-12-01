import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/habit_service.dart';

class CreateHabitStep2Screen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String iconCode;
  final int colorValue;

  const CreateHabitStep2Screen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.iconCode,
    required this.colorValue,
  });

  @override
  State<CreateHabitStep2Screen> createState() => _CreateHabitStep2ScreenState();
}

class _CreateHabitStep2ScreenState extends State<CreateHabitStep2Screen> {
  List<String> _groups = ["Sáng", "Trưa", "Chiều", "Tối", "Khác"];
  String _selectedGroup = "Khác";
  List<int> _selectedWeekdays = [1, 2, 3, 4, 5, 6, 7]; 
  
  // [CẬP NHẬT] Thêm 1 và các lựa chọn khác
  int _targetDays = 0; 
  final List<int> _defaultTargetOptions = [0, 1, 7, 21, 30, 90, 365]; 

  DateTime _startDate = DateTime.now();
  final TextEditingController _targetDetailController = TextEditingController(text: "Đạt được tất cả");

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

  // [MỚI] Hộp thoại nhập số ngày tùy chỉnh
  void _showCustomDayInputDialog() {
    TextEditingController customDayController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Số ngày tùy chỉnh"),
        content: TextField(
          controller: customDayController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "Nhập số ngày (VD: 45)",
            suffixText: "ngày",
          ),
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

  @override
  Widget build(BuildContext context) {
    // [LOGIC MỚI] Tạo danh sách hiển thị cho Dropdown
    // 1. Lấy danh sách mặc định
    List<int> displayOptions = List.from(_defaultTargetOptions);
    
    // 2. Nếu giá trị hiện tại (_targetDays) là số lạ (do người dùng tự nhập), thêm nó vào list để hiển thị được
    if (!displayOptions.contains(_targetDays)) {
      displayOptions.add(_targetDays);
      displayOptions.sort(); // Sắp xếp lại cho đẹp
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
            // --- KHUNG TẦN SỐ ---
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
                      Column(
                        children: [
                          const Text("HÀNG NGÀY", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                          Container(margin: const EdgeInsets.only(top: 4), width: 40, height: 3, color: Colors.blue)
                        ],
                      ),
                      const SizedBox(width: 20),
                      const Text("HÀNG TUẦN", style: TextStyle(color: Colors.grey)),
                      const SizedBox(width: 20),
                      const Text("KHOẢNG TG", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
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
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // --- CÀI ĐẶT MỤC TIÊU & NGÀY ---
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  // Mục tiêu chi tiết
                  ListTile(
                    title: const Text("Mục tiêu chi tiết", style: TextStyle(fontSize: 16)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: Text(
                            (_targetDetailController.text.isEmpty || _targetDetailController.text == "Đạt được tất cả") 
                                ? "Đạt được tất cả" 
                                : _targetDetailController.text,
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
                  
                  // Ngày bắt đầu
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
                  
                  // Số ngày thực hiện
                  ListTile(
                    title: const Text("Số ngày thực hiện", style: TextStyle(fontSize: 16)),
                    subtitle: const Text("Tổng số ngày cần làm", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _targetDays,
                        // Tạo items: List có sẵn + Item hiện tại (nếu lạ) + Item "Tùy chỉnh"
                        items: [
                          ...displayOptions.map((e) {
                            String label = e == 0 ? "Mãi mãi" : "$e ngày";
                            return DropdownMenuItem(value: e, child: Text(label, style: const TextStyle(color: Colors.blue, fontSize: 16)));
                          }),
                          // [MỚI] Item đặc biệt để mở dialog nhập
                          const DropdownMenuItem(
                            value: -1, 
                            child: Text("Tùy chỉnh...", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 16))
                          ),
                        ],
                        onChanged: (val) {
                          if (val == -1) {
                            // Nếu chọn Tùy chỉnh -> Hiện dialog
                            _showCustomDayInputDialog();
                          } else {
                            setState(() => _targetDays = val!);
                          }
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

            const SizedBox(height: 40),

            // NÚT LƯU
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: () async {
                  await HabitService.instance.addHabit(
                    title: widget.title,
                    description: widget.subtitle,
                    iconCode: widget.iconCode,
                    colorValue: widget.colorValue,
                    group: _selectedGroup,
                    startDate: _startDate,
                    targetDays: _targetDays,
                    frequency: _selectedWeekdays,
                    targetDetails: _targetDetailController.text,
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
}