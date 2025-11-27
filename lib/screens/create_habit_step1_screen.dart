import 'package:flutter/material.dart';
import 'create_habit_step2_screen.dart'; // Import trang bước 2

class CreateHabitStep1Screen extends StatefulWidget {
  final String initialTitle;
  final String initialSubtitle;
  final String initialIcon;
  final int initialColorValue;

  const CreateHabitStep1Screen({
    super.key,
    this.initialTitle = '',
    this.initialSubtitle = '',
    this.initialIcon = '😊',
    this.initialColorValue = 0xFF2196F3,
  });

  @override
  State<CreateHabitStep1Screen> createState() => _CreateHabitStep1ScreenState();
}

class _CreateHabitStep1ScreenState extends State<CreateHabitStep1Screen> {
  late TextEditingController _nameController;
  late TextEditingController _quoteController;
  late String _selectedIcon;
  late int _selectedColor;

  // Danh sách icon giả lập tạm thời
  final List<String> _sampleIcons = ['😊', '💧', '🍞', '🍌', '☀', '💤', '📖', '🏃', '💰', '🎵'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialTitle);
    _quoteController = TextEditingController(text: widget.initialSubtitle);
    _selectedIcon = widget.initialIcon;
    _selectedColor = widget.initialColorValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quoteController.dispose();
    super.dispose();
  }

  void _goToNextStep() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập tên thói quen")));
      return;
    }
    
    // Chuyển sang bước 2, truyền dữ liệu đi
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateHabitStep2Screen(
          title: _nameController.text.trim(),
          subtitle: _quoteController.text.trim(),
          iconCode: _selectedIcon,
          colorValue: _selectedColor,
        ),
      ),
    );
  }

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
            // 1. Tên
            const Text("Tên", style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: TextField(
                controller: _nameController,
                decoration: const InputDecoration(border: InputBorder.none, hintText: "Nhập tên thói quen"),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // 2. Biểu tượng (Giả lập Grid)
            const Text("Biểu tượng", style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                children: _sampleIcons.map((icon) {
                  bool isSelected = icon == _selectedIcon;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIcon = icon),
                    child: Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: isSelected ? Color(_selectedColor).withOpacity(0.2) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: isSelected ? Border.all(color: Color(_selectedColor), width: 2) : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(icon, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // 3. Trích dẫn
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Trích dẫn", style: TextStyle(fontSize: 16, color: Colors.grey)),
                IconButton(icon: const Icon(Icons.refresh, color: Colors.blue), onPressed: (){})
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: TextField(
                controller: _quoteController,
                maxLines: 2,
                decoration: const InputDecoration(border: InputBorder.none, hintText: "Nhập câu trích dẫn tạo động lực"),
              ),
            ),

            const SizedBox(height: 40),

            // NÚT KẾ TIẾP
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _goToNextStep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Kế tiếp", style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}