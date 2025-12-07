import 'package:flutter/material.dart';
import 'create_habit_step2_screen.dart'; 
import 'dart:math'; // Import để dùng hàm Random

class CreateHabitStep1Screen extends StatefulWidget {
  final String initialTitle;
  final String initialSubtitle;
  final String initialIcon;
  final int initialColorValue;

  // [MỚI] Các tham số bổ sung từ AI
  final String? aiQuote;
  final String? aiTime;      // Dạng "HH:mm"
  final int? aiTargetDays;

  const CreateHabitStep1Screen({
    super.key,
    this.initialTitle = '',
    this.initialSubtitle = '',
    this.initialIcon = '😊',
    this.initialColorValue = 0xFF2196F3,
    this.aiQuote,
    this.aiTime,
    this.aiTargetDays,
  });

  @override
  State<CreateHabitStep1Screen> createState() => _CreateHabitStep1ScreenState();
}

class _CreateHabitStep1ScreenState extends State<CreateHabitStep1Screen> {
  late TextEditingController _nameController;
  late TextEditingController _quoteController;
  late TextEditingController _letterContentController;

  bool _isIconMode = true; 
  late String _selectedIcon;
  late int _selectedColorValue;

  // --- DANH SÁCH TRÍCH DẪN TIẾNG VIỆT ---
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

  final List<Color> _availableColors = [
    const Color(0xFFEF9A9A), const Color(0xFFF44336), const Color(0xFFFFCC80),
    const Color(0xFFFFEB3B), const Color(0xFFC5E1A5), const Color(0xFF4CAF50),
    const Color(0xFF64B5F6), const Color(0xFF81D4FA), const Color(0xFFB39DDB),
    const Color(0xFF9E9E9E),
  ];

  final List<String> _sampleIcons = [
    '😊', '😢', '😡', '😴', '😎', '🥳', '🤔', '😍', '🧘', '🤰',
    '💧', '☕', '🍺', '🍷', '🍞', '🍎', '🍌', '🍔', '🍕', '🥗', '💊', '🩺',
    '☀', '🌙', '🌧', '❄', '⚡', '🌈', '⏰', '📅',
    '🏃', '🏋️', '🚴', '🏊', '🚶', '🤸', '⚽', '🏀', '🎾', '🏸',
    '📖', '💻', '💰', '🎵', '🎨', '✈', '🚗', '🏠', '🛒', '🧹', '🧺', '📞', '📧', 'zzz'
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialTitle);
    
    String initialQuote = widget.aiQuote ?? 
        (widget.initialSubtitle.isNotEmpty ? widget.initialSubtitle : _quotes[Random().nextInt(_quotes.length)]);
        
    _quoteController = TextEditingController(text: initialQuote);
    _selectedIcon = widget.initialIcon;
    _selectedColorValue = widget.initialColorValue;
    _letterContentController = TextEditingController(text: "A");
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quoteController.dispose();
    _letterContentController.dispose();
    super.dispose();
  }

  // --- HÀM RANDOM TRÍCH DẪN ---
  void _randomizeQuote() {
    setState(() {
      _quoteController.text = _quotes[Random().nextInt(_quotes.length)];
    });
  }

  void _goToNextStep() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng nhập tên thói quen")));
      return;
    }
    String finalIcon;
    if (_isIconMode) {
      finalIcon = _selectedIcon;
    } else {
      String text = _letterContentController.text.trim();
      if (text.isEmpty && _nameController.text.isNotEmpty) {
        text = _nameController.text[0].toUpperCase();
      }
      finalIcon = text.isNotEmpty ? text : "A";
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateHabitStep2Screen(
          title: _nameController.text.trim(),
          subtitle: _quoteController.text.trim(),
          iconCode: finalIcon, 
          colorValue: _selectedColorValue,
          // [MỚI] Truyền tiếp dữ liệu AI sang Step 2
          suggestedTime: widget.aiTime,
          suggestedTargetDays: widget.aiTargetDays,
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
            const Text("Biểu tượng", style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 10),
            
            Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _isIconMode = true),
                  child: Container(
                    width: 60, height: 60,
                    margin: const EdgeInsets.only(right: 15),
                    decoration: BoxDecoration(
                      color: _isIconMode ? const Color(0xFFC5E1A5) : Colors.grey.shade200, 
                      shape: BoxShape.circle,
                      border: _isIconMode ? Border.all(color: Colors.green, width: 2) : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(_selectedIcon, style: const TextStyle(fontSize: 30)),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _isIconMode = false),
                  child: Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: !_isIconMode ? Color(_selectedColorValue).withOpacity(0.3) : Colors.grey.shade200,
                      shape: BoxShape.circle,
                      border: !_isIconMode ? Border.all(color: Color(_selectedColorValue), width: 2) : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _letterContentController.text.isEmpty ? "A" : _letterContentController.text, 
                      style: TextStyle(fontSize: 30, color: !_isIconMode ? Colors.black : Colors.grey)
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: _isIconMode ? _buildEmojiGrid() : _buildLetterAndColorPicker(),
            ),

            const SizedBox(height: 24),

            // 3. TRÍCH DẪN (Đã gắn hàm random)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Trích dẫn", style: TextStyle(fontSize: 16, color: Colors.grey)),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.blue), 
                  onPressed: _randomizeQuote, // Gọi hàm random ở đây
                )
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
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ... (Giữ nguyên các hàm _buildEmojiGrid và _buildLetterAndColorPicker)
  Widget _buildEmojiGrid() {
    return Wrap(
      spacing: 20, runSpacing: 20, alignment: WrapAlignment.center,
      children: _sampleIcons.map((icon) {
        bool isSelected = icon == _selectedIcon;
        return GestureDetector(
          onTap: () => setState(() => _selectedIcon = icon),
          child: Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFC5E1A5) : Colors.grey.shade100,
              shape: BoxShape.circle,
              border: isSelected ? Border.all(color: Colors.green, width: 2) : null,
            ),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 24)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLetterAndColorPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Nội dung", style: TextStyle(fontSize: 16, color: Colors.black87)),
            SizedBox(
              width: 100,
              child: TextField(
                controller: _letterContentController,
                maxLength: 2, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(counterText: "", isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 5), border: UnderlineInputBorder(), hintText: "A"),
                onChanged: (val) { setState(() {}); },
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text("Màu sắc", style: TextStyle(fontSize: 16, color: Colors.black87)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12, runSpacing: 12,
          children: _availableColors.map((color) {
            bool isSelected = color.value == _selectedColorValue;
            return GestureDetector(
              onTap: () => setState(() => _selectedColorValue = color.value),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: color, shape: BoxShape.circle,
                  border: isSelected ? Border.all(color: Colors.black54, width: 3) : null,
                  boxShadow: [if(isSelected) BoxShadow(color: Colors.black26, blurRadius: 4, spreadRadius: 1)]
                ),
                child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
              ),
            );
          }).toList(),
        )
      ],
    );
  }
}