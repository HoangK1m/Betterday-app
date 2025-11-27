import 'package:flutter/material.dart';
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
  // Danh sách nhóm cố định
  final List<String> _groups = ["Sáng", "Trưa", "Chiều", "Tối", "Khác"];
  // Mặc định chọn "Khác"
  String _selectedGroup = "Khác";

  @override
  Widget build(BuildContext context) {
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
            // 1. Tần số (Giữ nguyên giao diện tĩnh)
            const Text("Tần số", style: TextStyle(fontSize: 16, color: Colors.black87)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildTabButton("HÀNG NGÀY", true),
                      const SizedBox(width: 15),
                      _buildTabButton("HÀNG TUẦN", false),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: ["T2", "T3", "T4", "T5", "T6", "T7", "CN"].map((day) {
                      return CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFF2196F3),
                        child: Text(day, style: const TextStyle(color: Colors.white, fontSize: 12)),
                      );
                    }).toList(),
                  )
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 2. Các mục cấu hình khác
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  _buildSettingItem("Mục tiêu", "Đạt được tất cả"),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildSettingItem("Ngày bắt đầu", "hôm nay"),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // 3. PHÂN NHÓM THUỘC VỀ (Đã sửa logic chọn)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Phân nhóm thuộc về", style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _groups.map((group) {
                      bool isSelected = _selectedGroup == group;
                      return ChoiceChip(
                        label: Text(group),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedGroup = group);
                          }
                        },
                        selectedColor: const Color(0xFF2196F3),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        backgroundColor: Colors.grey.shade100,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: isSelected ? const Color(0xFF2196F3) : Colors.transparent),
                        ),
                      );
                    }).toList(),
                  )
                ],
              ),
            ),

            const SizedBox(height: 40),

            // NÚT LƯU
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  await HabitService.instance.addHabit(
                    title: widget.title,
                    description: widget.subtitle,
                    iconCode: widget.iconCode,
                    colorValue: widget.colorValue,
                    group: _selectedGroup, // <--- Truyền nhóm đã chọn
                  );

                  if (context.mounted) {
                     Navigator.of(context).popUntil((route) => route.isFirst);
                     ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(content: Text("Đã tạo thói quen thành công!"), backgroundColor: Colors.green),
                     );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Lưu", style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
  
  // (Các hàm helper _buildTabButton, _buildSettingItem giữ nguyên)
  Widget _buildTabButton(String text, bool isSelected) {
    return Column(
      children: [
        Text(text, style: TextStyle(color: isSelected ? const Color(0xFF2196F3) : Colors.grey, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
        if (isSelected) Container(margin: const EdgeInsets.only(top: 4), width: 30, height: 2, color: const Color(0xFF2196F3))
      ],
    );
  }

  Widget _buildSettingItem(String title, String value) {
    return ListTile(
      title: Text(title, style: const TextStyle(fontSize: 16)),
      trailing: Row(children: [Text(value, style: const TextStyle(color: Colors.grey, fontSize: 14)), const SizedBox(width: 5), const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey)], mainAxisSize: MainAxisSize.min),
      onTap: () {},
    );
  }
}