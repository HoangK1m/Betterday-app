import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/habit_service.dart';
import 'create_habit_step1_screen.dart';
import '../admin/admin_template_manager.dart'; 
import '../../services/ai_service.dart';

class AddHabitScreen extends StatefulWidget {
  const AddHabitScreen({Key? key}) : super(key: key);

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> with TickerProviderStateMixin {
  TabController? _tabController;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdminRole();
    // Gọi seed để đảm bảo có dữ liệu, nhưng không await chặn UI
    HabitService.instance.seedCategories();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _checkAdminRole() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (mounted && doc.exists && doc.data()?['role'] == 'admin') {
        setState(() => _isAdmin = true);
      }
    }
  }

  void _onTemplateSelected(Map<String, dynamic> template) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateHabitStep1Screen(
          initialTitle: template['title'],
          initialSubtitle: template['subtitle'],
          initialIcon: template['iconCode'],
          initialColorValue: template['colorValue'],
        ),
      ),
    );
  }

  // Hàm tạo thói quen mới hoàn toàn
  void _createNewHabit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateHabitStep1Screen(
          initialTitle: "",
          initialSubtitle: "",
          initialIcon: "😊", 
          initialColorValue: 4294198070, // Màu xanh mặc định
        ),
      ),
    );
  }

  void _showAIGoalDialog() {
    TextEditingController goalController = TextEditingController();
    bool isGenerating = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Row(
              children: const [
                Icon(Icons.auto_awesome, color: Colors.purpleAccent),
                SizedBox(width: 8),
                Text("AI Gợi ý thói quen"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Nhập mục tiêu của bạn (VD: Giảm cân, Học giỏi Toán, Ngủ sớm...)", 
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 10),
                TextField(
                  controller: goalController,
                  decoration: const InputDecoration(
                    hintText: "Mục tiêu của bạn là gì?",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                if (isGenerating)
                  const Column(
                    children: [
                      CircularProgressIndicator(color: Colors.purpleAccent),
                      SizedBox(height: 10),
                      Text("AI đang suy nghĩ...", style: TextStyle(color: Colors.purpleAccent)),
                    ],
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isGenerating ? null : () => Navigator.pop(context),
                child: const Text("Hủy"),
              ),
              ElevatedButton.icon(
                onPressed: isGenerating ? null : () async {
                  if (goalController.text.trim().isEmpty) return;

                  setStateDialog(() => isGenerating = true); // Bật loading

                  // Gọi AI
                  List<Map<String, dynamic>> suggestions = await AIService.instance.generateHabits(goalController.text);

                  if (mounted) {
                    Navigator.pop(context); // Đóng dialog nhập
                    if (suggestions.isNotEmpty) {
                      _showSuggestionsList(suggestions); // Hiện danh sách kết quả
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("AI không phản hồi hoặc lỗi mạng. Thử lại nhé!")),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.send),
                label: const Text("Gợi ý"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.purpleAccent, foregroundColor: Colors.white),
              ),
            ],
          );
        },
      ),
    );
  }
  // Hàm điền dữ liệu vào form (Chuyển sang bước 1)
  void _onAIHabitSelected(Map<String, dynamic> data) {
    try {
      // 1. Xử lý màu sắc an toàn (Tránh crash nếu AI trả về mã màu lạ)
      int colorVal = 0xFF2196F3; // Màu mặc định (Xanh)
      
      if (data['color'] != null) {
        try {
          String hex = data['color'].toString().trim().replaceAll('#', '');
          // Nếu chuỗi hex không hợp lệ (không phải ký tự 0-9, A-F), bỏ qua luôn
          if (RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
             if (hex.startsWith('0x')) hex = hex.substring(2);
             if (hex.length == 6) {
               hex = "FF$hex"; // Thêm độ trong suốt nếu thiếu
               colorVal = int.parse(hex, radix: 16);
             } else if (hex.length == 8) {
               colorVal = int.parse(hex, radix: 16);
             }
          }
        } catch (e) {
          debugPrint("⚠️ Lỗi parse màu từ AI: $e. Dùng màu mặc định.");
          colorVal = 0xFF2196F3; // Reset về màu mặc định nếu lỗi
        }
      }

      // 2. Xử lý số ngày mục tiêu an toàn
      int? targetDays;
      if (data['targetDays'] != null) {
        // Chuyển đổi an toàn dù AI trả về String hay Int
        targetDays = int.tryParse(data['targetDays'].toString());
      }

      // 3. Chuyển trang
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CreateHabitStep1Screen(
            initialTitle: data['title'] ?? '',
            initialSubtitle: data['description'] ?? '',
            initialIcon: data['icon'] ?? '🤖',
            initialColorValue: colorVal,
            aiQuote: data['quote'],
            aiTime: data['time'],
            aiTargetDays: targetDays,
          ),
        ),
      );
    } catch (e) {
      debugPrint("❌ Lỗi nghiêm trọng khi chọn AI Habit: $e");
      // Hiển thị thông báo để người dùng biết có lỗi
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lỗi dữ liệu từ AI. Vui lòng thử lại mục tiêu khác.")),
      );
    }
  }
  // Hàm hiển thị danh sách kết quả trả về từ AI
  void _showSuggestionsList(List<Map<String, dynamic>> suggestions) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true, // Cho phép full chiều cao nếu cần
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 500, // Tăng chiều cao để dễ nhìn
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("AI khuyên bạn nên làm:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            const Text("Chọn 1 thói quen để thêm vào lịch trình", style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 15),
            Expanded(
              child: ListView.separated(
                itemCount: suggestions.length,
                separatorBuilder: (c, i) => const Divider(),
                itemBuilder: (context, index) {
                  final item = suggestions[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple.shade50,
                      child: Text(item['icon'] ?? '✨', style: const TextStyle(fontSize: 24)),
                    ),
                    title: Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['description'] ?? ''),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (item['time'] != null) 
                              _buildTag(Icons.access_time, item['time']),
                            const SizedBox(width: 8),
                            if (item['targetDays'] != null) 
                              _buildTag(Icons.calendar_month, "${item['targetDays']} ngày"),
                          ],
                        )
                      ],
                    ),
                    trailing: IconButton(
                        icon: const Icon(Icons.add_circle, color: Colors.blue, size: 32),
                        onPressed: () {
                          // 2. Đảo ngược thứ tự: Đóng Dialog trước -> Rồi mới chuyển trang
                          Navigator.pop(context); 
                          _onAIHabitSelected(item);
                        },
                      ),
                      // Cũng cập nhật logic cho việc bấm vào cả dòng
                      onTap: () {
                        Navigator.pop(context);
                        _onAIHabitSelected(item);
                      },
                    );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildTag(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(4)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    // SỬ DỤNG STREAM BUILDER ĐỂ TRÁNH LỖI XOAY VÒNG
    return StreamBuilder<DocumentSnapshot>(
      stream: HabitService.instance.getCategories(),
      builder: (context, snapshot) {
        // 1. Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // 2. Lấy dữ liệu
        List<String> categories = [];
        if (snapshot.hasData && snapshot.data!.exists) {
          categories = List<String>.from(snapshot.data!.get('list') ?? []);
        }

        // Nếu rỗng thì dùng mặc định để không lỗi
        if (categories.isEmpty) {
          categories = ['Được đề xuất', 'Cuộc sống', 'Sức khỏe'];
        }

        // 3. Quản lý TabController
        if (_tabController == null || _tabController!.length != categories.length) {
          _tabController?.dispose();
          _tabController = TabController(length: categories.length, vsync: this);
        }

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text('Bộ sưu tập', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              // [MỚI] NÚT AI Ở ĐÂY
              Container(
                margin: const EdgeInsets.only(right: 10),
                child: IconButton(
                  tooltip: "AI Gợi ý",
                  icon: const Icon(Icons.auto_awesome, color: Colors.purpleAccent), // Icon lấp lánh
                  onPressed: _showAIGoalDialog,
                ),
              ),
              if (_isAdmin)
                IconButton(
                  tooltip: "Quản lý mẫu (Admin)",
                  icon: const Icon(Icons.settings, color: Colors.blue),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminTemplateManagerScreen()));
                  },
                )
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              labelColor: Colors.blue,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.blue,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              tabs: categories.map((cat) => Tab(text: cat)).toList(),
            ),
          ),
          body: Column(
            children: [
              // DANH SÁCH MẪU
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: categories.map((category) {
                    return _buildTemplateList(category);
                  }).toList(),
                ),
              ),
              
              // --- NÚT TẠO MỚI Ở DƯỚI CÙNG ---
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _createNewHabit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3), // Màu xanh
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text(
                      "Tạo một thói quen mới",
                      style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTemplateList(String category) {
    return StreamBuilder<QuerySnapshot>(
      stream: HabitService.instance.getHabitTemplates(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['category'] == category || (category == 'Được đề xuất' && data['category'] == 'Được đề xuất');
        }).toList();

        if (docs.isEmpty) return Center(child: Text("Chưa có mẫu nào cho mục $category"));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            return _buildTemplateItem(data);
          },
        );
      },
    );
  }

  Widget _buildTemplateItem(Map<String, dynamic> data) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 2)),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: Color(data['colorValue'] ?? 0xFFE0E0E0).withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(data['iconCode'] ?? '😊', style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['title'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(data['subtitle'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          InkWell(
            onTap: () => _onTemplateSelected(data),
            child: const Padding(
              padding: EdgeInsets.all(8.0),
              child: Icon(Icons.add, color: Colors.grey),
            ),
          )
        ],
      ),
    );
  }
}