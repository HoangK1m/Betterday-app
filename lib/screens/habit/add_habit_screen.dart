import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/habit_service.dart';
import 'create_habit_step1_screen.dart';
import '../admin/admin_template_manager.dart'; 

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