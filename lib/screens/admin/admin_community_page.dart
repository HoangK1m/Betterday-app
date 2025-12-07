import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math'; 
import '../../services/community_service.dart';
import 'package:intl/intl.dart';

class AdminCommunityPage extends StatefulWidget {
  const AdminCommunityPage({super.key});

  @override
  State<AdminCommunityPage> createState() => _AdminCommunityPageState();
}

class _AdminCommunityPageState extends State<AdminCommunityPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  final _titleController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _quoteController = TextEditingController();
  final _targetDaysController = TextEditingController();
  final _adminPostController = TextEditingController();
  
  String _selectedIcon = '🏆';
  int _selectedColor = 0xFF2196F3;
  
  // [MỚI] Biến theo dõi đang sửa thử thách nào
  String? _editingId;

  final List<String> _sampleQuotes = [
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

  final List<String> _sampleIcons = ['🏆', '🔥', '💧', '🏃', '📚', '🧘', '⏰', '💪', '🍎', '💤', '⭐', '🎯'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _randomQuote() {
    setState(() {
      _quoteController.text = _sampleQuotes[Random().nextInt(_sampleQuotes.length)];
    });
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      _titleController.clear();
      _subtitleController.clear();
      _quoteController.clear();
      _targetDaysController.clear();
      _selectedIcon = '🏆';
    });
  }

  // [MỚI] Hàm load dữ liệu lên form để sửa
  void _loadChallengeToEdit(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    setState(() {
      _editingId = doc.id;
      _titleController.text = data['title'];
      _subtitleController.text = data['subtitle'];
      _selectedIcon = data['iconCode'];
      
      // Lấy data từ habitData
      if (data['habitData'] != null) {
        _quoteController.text = data['habitData']['description'] ?? "";
        _targetDaysController.text = (data['habitData']['targetDays'] ?? 21).toString();
      }
    });
  }

  void _showIconPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 250,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: _sampleIcons.length,
            itemBuilder: (context, index) {
              return InkWell(
                onTap: () {
                  setState(() => _selectedIcon = _sampleIcons[index]);
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                  alignment: Alignment.center,
                  child: Text(_sampleIcons[index], style: const TextStyle(fontSize: 24)),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // [MỚI] Hàm xử lý Lưu (Thêm mới hoặc Cập nhật)
  void _handleSaveChallenge() async {
    if (_titleController.text.isEmpty) return;

    final habitData = {
      'title': _titleController.text,
      'targetDays': int.tryParse(_targetDaysController.text) ?? 21,
      'iconCode': _selectedIcon,
      'colorValue': _selectedColor,
      'description': _quoteController.text.isNotEmpty ? _quoteController.text : "Cố gắng lên!", 
      'frequency': [1,2,3,4,5,6,7]
    };

    if (_editingId == null) {
      // --- THÊM MỚI ---
      await FirebaseFirestore.instance.collection('challenges').add({
        'title': _titleController.text,
        'subtitle': _subtitleController.text,
        'iconCode': _selectedIcon,
        'colorValue': _selectedColor,
        'participants': [],
        'completedCount': 0,
        'habitData': habitData
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã thêm thử thách!")));
    } else {
      // --- CẬP NHẬT & RESET NGƯỜI THAM GIA ---
      await CommunityService.instance.updateChallengeAndReset(_editingId!, {
        'title': _titleController.text,
        'subtitle': _subtitleController.text,
        'iconCode': _selectedIcon,
        'colorValue': _selectedColor,
        'habitData': habitData
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã cập nhật và reset người tham gia!")));
    }
    
    _resetForm();
  }

  // ... (Giữ nguyên hàm postAdminAnnouncement) ...
  void _postAdminAnnouncement() async {
    if (_adminPostController.text.isEmpty) return;
    await CommunityService.instance.postAdminAnnouncement(_adminPostController.text);
    _adminPostController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã đăng thông báo hệ thống!")));
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text("Quản trị Cộng đồng", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.blue,
          tabs: const [Tab(text: "Quản lý Thử thách"), Tab(text: "Duyệt bài viết")],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChallengeManagerTab(),
          _buildPendingPostsTab(),
        ],
      ),
    );
  }

  Widget _buildChallengeManagerTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // [FIX] Header Form đổi chữ tùy trạng thái
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_editingId == null ? "Thêm Thử thách mới" : "Sửa Thử thách (Sẽ Reset)", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (_editingId != null)
                      TextButton(onPressed: _resetForm, child: const Text("Hủy"))
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    InkWell(
                      onTap: _showIconPicker,
                      child: Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
                        alignment: Alignment.center,
                        child: Text(_selectedIcon, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(labelText: "Tên thử thách", hintText: "VD: Dậy sớm 5h sáng", border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: _subtitleController, decoration: const InputDecoration(labelText: "Mô tả ngắn", border: OutlineInputBorder())),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _quoteController,
                        maxLines: 2,
                        decoration: const InputDecoration(labelText: "Câu trích dẫn", border: OutlineInputBorder()),
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.refresh, color: Colors.blue), onPressed: _randomQuote)
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _targetDaysController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: "Số ngày (VD: 21)", border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // [FIX] Nút Lưu thay đổi hành động tùy trạng thái
                    ElevatedButton.icon(
                      onPressed: _handleSaveChallenge,
                      icon: Icon(_editingId == null ? Icons.add : Icons.save),
                      label: Text(_editingId == null ? "TẠO NGAY" : "LƯU SỬA"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _editingId == null ? Colors.blue : Colors.orange, 
                        foregroundColor: Colors.white, 
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16)
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text("Danh sách Thử thách hiện có", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          
          StreamBuilder<QuerySnapshot>(
            stream: CommunityService.instance.getChallenges(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Text("Chưa có thử thách nào.");

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final habitData = data['habitData'] as Map<String, dynamic>? ?? {};

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(data['colorValue'] ?? 0xFF2196F3).withOpacity(0.1),
                        child: Text(data['iconCode'] ?? '🏆'),
                      ),
                      title: Text(data['title'] ?? 'No Title', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${habitData['targetDays'] ?? 0} ngày • ${data['participants']?.length ?? 0} người tham gia"),
                      // [FIX] Thêm nút Edit
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            tooltip: "Sửa & Reset",
                            onPressed: () => _loadChallengeToEdit(doc),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteChallenge(doc.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          )
        ],
      ),
    );
  }

  void _deleteChallenge(String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xóa thử thách?"),
        content: const Text("Hành động này không thể hoàn tác."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseFirestore.instance.collection('challenges').doc(docId).delete();
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          )
        ],
      ),
    );
  }

  // --- TAB 2: DUYỆT BÀI VIẾT (GIỮ NGUYÊN) ---
  Widget _buildPendingPostsTab() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.red.shade50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("📢 Đăng thông báo hệ thống", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _adminPostController,
                      decoration: const InputDecoration(hintText: "Nhập nội dung...", isDense: true, filled: true, fillColor: Colors.white, border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _postAdminAnnouncement,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                    child: const Text("Đăng"),
                  )
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('posts').where('status', isEqualTo: 'pending').orderBy('timestamp', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Center(child: Text("Tất cả bài viết đã được duyệt!"));

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final time = (data['timestamp'] as Timestamp?)?.toDate();
                  final timeStr = time != null ? DateFormat('dd/MM HH:mm').format(time) : "";

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(radius: 16, backgroundImage: data['avatarUrl'] != null ? NetworkImage(data['avatarUrl']) : null, child: data['avatarUrl'] == null ? const Icon(Icons.person, size: 16) : null),
                              const SizedBox(width: 8),
                              Text(data['authorName'] ?? 'Ẩn danh', style: const TextStyle(fontWeight: FontWeight.bold)),
                              const Spacer(),
                              Text(timeStr, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(data['content'] ?? ''),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(onPressed: () => CommunityService.instance.deletePost(docs[index].id), child: const Text("Từ chối", style: TextStyle(color: Colors.red))),
                              const SizedBox(width: 10),
                              ElevatedButton(onPressed: () => CommunityService.instance.publishPost(docs[index].id), style: ElevatedButton.styleFrom(backgroundColor: Colors.green), child: const Text("Duyệt bài", style: TextStyle(color: Colors.white))),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}