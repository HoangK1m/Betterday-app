                      import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/habit_service.dart';

class AdminTemplateManagerScreen extends StatefulWidget {
  const AdminTemplateManagerScreen({super.key});

  @override
  State<AdminTemplateManagerScreen> createState() => _AdminTemplateManagerScreenState();
}

class _AdminTemplateManagerScreenState extends State<AdminTemplateManagerScreen> with TickerProviderStateMixin {
  TabController? _tabController; 

  // [SỬA] Rút gọn danh sách còn 20 Icon cần thiết nhất
  final List<String> _extendedIcons = [
    '😊', '😢', '😡', '😴', '😎', // Cảm xúc
    '💧', '☕', '🍎', '🍔',       // Ăn uống
    '☀', '🌙', '🌧',             // Thời tiết/Ngày đêm
    '🏃', '🧘', '⚽',             // Thể thao
    '📖', '💻', '💰', '🎵', '💊'  // Hoạt động khác
  ];

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  // --- DIALOG QUẢN LÝ DANH MỤC ---
  void _showCategoryManager(List<String> currentCategories) {
    List<String> tempCategories = List.from(currentCategories);
    TextEditingController catController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text("Quản lý Danh mục"),
            // [FIX LAYOUT] Bọc SizedBox width: maxFinite để tránh lỗi RenderBox
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: catController,
                          decoration: const InputDecoration(
                            hintText: "Tên danh mục mới",
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Colors.blue),
                        onPressed: () {
                          if (catController.text.trim().isNotEmpty) {
                            setStateDialog(() {
                              tempCategories.add(catController.text.trim());
                              catController.clear();
                            });
                          }
                        },
                      )
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  
                  tempCategories.isEmpty 
                  ? const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text("Chưa có danh mục nào"),
                    )
                  : SizedBox(
                      height: 300, // Giới hạn chiều cao danh sách
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: tempCategories.length,
                        itemBuilder: (context, index) {
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(tempCategories[index]),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () {
                                setStateDialog(() {
                                  tempCategories.removeAt(index);
                                });
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
              ElevatedButton(
                onPressed: () async {
                  await HabitService.instance.updateCategories(tempCategories);
                  if (mounted) Navigator.pop(context);
                },
                child: const Text("Lưu thay đổi"),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- DIALOG THÊM/SỬA THÓI QUEN ---
  void _showEditorDialog(List<String> categories, {DocumentSnapshot? doc}) {
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng tạo ít nhất 1 danh mục trước!")),
      );
      return;
    }

    final bool isEditing = doc != null;
    final data = isEditing ? doc.data() as Map<String, dynamic> : {};

    final titleController = TextEditingController(text: isEditing ? data['title'] : '');
    final subtitleController = TextEditingController(text: isEditing ? data['subtitle'] : '');
    
    // Chọn danh mục an toàn
    int safeIndex = 0;
    if (_tabController != null && _tabController!.index < categories.length) {
      safeIndex = _tabController!.index;
    }
    String currentTabCategory = categories[safeIndex];

    String selectedCategory = isEditing 
        ? (categories.contains(data['category']) ? data['category'] : categories.first) 
        : currentTabCategory;
        
    String selectedIcon = isEditing ? (data['iconCode'] ?? '😊') : '😊';
    int selectedColor = isEditing ? (data['colorValue'] ?? 4294198070) : 4294198070;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(isEditing ? "Sửa mẫu" : "Thêm mẫu mới"),
            // [FIX LAYOUT] QUAN TRỌNG NHẤT: Bọc content bằng SizedBox maxFinite
            content: SizedBox(
              width: double.maxFinite, 
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController, 
                      decoration: const InputDecoration(labelText: "Tên thói quen")
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: subtitleController, 
                      decoration: const InputDecoration(labelText: "Mô tả ngắn")
                    ),
                    const SizedBox(height: 20),
                    
                    // Dropdown
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: "Danh mục"),
                      isExpanded: true, // Cái này hay gây lỗi nếu không có SizedBox bọc ngoài
                      items: categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                      onChanged: (val) => setStateDialog(() => selectedCategory = val!),
                    ),
                    
                    const SizedBox(height: 20),
                    const Text("Chọn Biểu tượng:", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    
                    // Khung chọn Icon
                    Container(
                      height: 200, 
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5, // 5 icon 1 hàng (20 icon = 4 hàng đẹp)
                          crossAxisSpacing: 8, 
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _extendedIcons.length,
                        itemBuilder: (context, index) {
                          final icon = _extendedIcons[index];
                          final isSelected = selectedIcon == icon;
                          return GestureDetector(
                            onTap: () => setStateDialog(() => selectedIcon = icon),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.blue.withOpacity(0.2) : Colors.transparent,
                                border: isSelected ? Border.all(color: Colors.blue) : null,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(icon, style: const TextStyle(fontSize: 24)),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
              ElevatedButton(
                onPressed: () async {
                  if (titleController.text.isEmpty) return;
                  if (isEditing) {
                    await HabitService.instance.updateHabitTemplate(
                      docId: doc.id,
                      title: titleController.text,
                      subtitle: subtitleController.text,
                      category: selectedCategory,
                      iconCode: selectedIcon,
                      colorValue: selectedColor,
                    );
                  } else {
                    await HabitService.instance.addHabitTemplate(
                      title: titleController.text,
                      subtitle: subtitleController.text,
                      category: selectedCategory,
                      iconCode: selectedIcon,
                      colorValue: selectedColor,
                    );
                  }
                  if (mounted) Navigator.pop(context);
                },
                child: const Text("Lưu"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDelete(String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xóa mẫu này?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          TextButton(
            onPressed: () async {
              await HabitService.instance.deleteHabitTemplate(docId);
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: HabitService.instance.getCategories(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));

        List<String> categories = [];
        if (snapshot.data!.exists) {
          categories = List<String>.from(snapshot.data!.get('list') ?? []);
        }

        if (categories.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text("Quản lý Bộ sưu tập"), backgroundColor: Colors.white, elevation: 0, leading: const BackButton(color: Colors.black)),
            body: Center(
              child: ElevatedButton(
                onPressed: () => _showCategoryManager(categories), 
                child: const Text("Thêm danh mục ngay")
              ),
            ),
          );
        }

        if (_tabController == null || _tabController!.length != categories.length) {
          _tabController?.dispose();
          _tabController = TabController(length: categories.length, vsync: this);
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F7),
          appBar: AppBar(
            title: const Text("Quản lý Bộ sưu tập", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white,
            elevation: 0,
            leading: const BackButton(color: Colors.black),
            actions: [
              IconButton(
                tooltip: "Chỉnh sửa danh mục",
                icon: const Icon(Icons.category, color: Colors.blue),
                onPressed: () => _showCategoryManager(categories),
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
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              tabs: categories.map((cat) => Tab(text: cat)).toList(),
            ),
          ),
          
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showEditorDialog(categories),
            backgroundColor: Colors.blue,
            child: const Icon(Icons.add),
          ),
          
          body: TabBarView(
            controller: _tabController,
            children: categories.map((category) => _buildList(category, categories)).toList(),
          ),
        );
      },
    );
  }

  Widget _buildList(String category, List<String> allCategories) {
    return StreamBuilder<QuerySnapshot>(
      stream: HabitService.instance.getHabitTemplates(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          if (category == 'Được đề xuất') return data['category'] == 'Được đề xuất';
          return data['category'] == category;
        }).toList();

        if (docs.isEmpty) return Center(child: Text("Chưa có mẫu nào cho mục $category"));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            
            int colorVal = data['colorValue'] ?? 0xFF2196F3;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(colorVal).withOpacity(0.2),
                  child: Text(data['iconCode'] ?? '😊', style: const TextStyle(fontSize: 20)),
                ),
                title: Text(data['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(data['subtitle'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showEditorDialog(allCategories, doc: doc),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _confirmDelete(doc.id),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}