import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // [CẦN THÊM] Để lấy ID người đang đăng nhập
import '../../services/admin_service.dart';

enum SortType { newest, oldest, a_z, z_a }

class ManageUsersPage extends StatefulWidget {
  const ManageUsersPage({super.key});

  @override
  State<ManageUsersPage> createState() => _ManageUsersPageState();
}

class _ManageUsersPageState extends State<ManageUsersPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";
  SortType _currentSort = SortType.newest; 
  bool _filterAdminOnly = false; 

  // [MỚI] Lấy ID của người đang dùng app (Chính là bạn)
  final String _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.toLowerCase();
      });
    });
  }

  // --- 1. TÍNH NĂNG PREMIUM ---
  void _showPremiumLock() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.star, color: Colors.amber),
            SizedBox(width: 8),
            Text("Tính năng Premium"),
          ],
        ),
        content: const Text("Vui lòng nâng cấp lên phiên bản Premium để sử dụng tính năng Xóa người dùng vĩnh viễn."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text("Đóng", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
            onPressed: () {
              Navigator.pop(context);
            }, 
            child: const Text("Nâng cấp ngay", style: TextStyle(color: Colors.black)),
          )
        ],
      ),
    );
  }

  // --- 2. TỰ HỦY QUYỀN ADMIN (TỪ CHỨC) ---
  void _confirmResignAdmin() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Từ chức Admin?"),
        content: const Text("Bạn có chắc muốn hủy quyền Quản trị viên của CHÍNH MÌNH?\n\nSau khi đồng ý, bạn sẽ mất quyền truy cập vào trang này ngay lập tức."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(context); // Đóng dialog
              
              // Hạ cấp chính mình
              await AdminService.instance.updateUserRole(_currentUserId, 'user');
              
              if (mounted) {
                // Đóng trang quản lý ngay lập tức vì không còn là admin
                Navigator.of(context).pop(); 
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Bạn đã trở thành User thường.")),
                );
              }
            },
            child: const Text("Xác nhận", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Dialog cấp quyền User -> Admin
  void _showGrantAdminDialog(String uid, String email) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Cấp quyền Admin"),
        content: Text("Bạn muốn nâng cấp $email thành Quản trị viên?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await AdminService.instance.updateUserRole(uid, 'admin');
               if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Đã cấp quyền Admin thành công")),
                );
              }
            },
            child: const Text("Đồng ý"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text("Quản lý người dùng", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          PopupMenuButton<dynamic>(
            icon: const Icon(Icons.filter_list, color: Colors.blue),
            onSelected: (result) {
              if (result is SortType) {
                setState(() => _currentSort = result);
              } else if (result == 'toggle_admin') {
                setState(() => _filterAdminOnly = !_filterAdminOnly);
              }
            },
            itemBuilder: (BuildContext context) => [
              CheckedPopupMenuItem(
                value: 'toggle_admin',
                checked: _filterAdminOnly,
                child: const Text("Chỉ hiện Admin"),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: SortType.newest, child: Text('Mới nhất')),
              const PopupMenuItem(value: SortType.oldest, child: Text('Cũ nhất')),
              const PopupMenuItem(value: SortType.a_z, child: Text('Tên A-Z')),
              const PopupMenuItem(value: SortType.z_a, child: Text('Tên Z-A')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // THANH TÌM KIẾM
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Tìm kiếm email...",
                prefixIcon: const Icon(Icons.search),
                filled: true, fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          
          // DANH SÁCH USER
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: AdminService.instance.getAllUsers(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                List<DocumentSnapshot> docs = snapshot.data!.docs;

                // LỌC & SẮP XẾP
                if (_searchText.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final email = (data['email'] ?? '').toString().toLowerCase();
                    return email.contains(_searchText);
                  }).toList();
                }
                if (_filterAdminOnly) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return data['role'] == 'admin';
                  }).toList();
                }
                docs.sort((a, b) {
                  final dataA = a.data() as Map<String, dynamic>;
                  final dataB = b.data() as Map<String, dynamic>;
                  final timeA = (dataA['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
                  final timeB = (dataB['createdAt'] as Timestamp?)?.toDate() ?? DateTime(2000);
                  final emailA = (dataA['email'] ?? '').toString();
                  final emailB = (dataB['email'] ?? '').toString();

                  switch (_currentSort) {
                    case SortType.newest: return timeB.compareTo(timeA);
                    case SortType.oldest: return timeA.compareTo(timeB);
                    case SortType.a_z: return emailA.compareTo(emailB);
                    case SortType.z_a: return emailB.compareTo(emailA);
                  }
                });

                if (docs.isEmpty) return const Center(child: Text("Không tìm thấy kết quả"));

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final uid = docs[index].id;
                    final email = data['email'] ?? 'No Email';
                    final role = data['role'] ?? 'user';
                    
                    final isTargetAdmin = role == 'admin';
                    // [MỚI] Kiểm tra xem item này có phải là chính mình không?
                    final isMe = uid == _currentUserId; 

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isTargetAdmin ? Colors.blue.shade100 : Colors.grey.shade200,
                          child: Icon(isTargetAdmin ? Icons.verified : Icons.person, color: isTargetAdmin ? Colors.blue : Colors.grey),
                        ),
                        title: Text(email, style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                        subtitle: Row(
                          children: [
                            Text(isTargetAdmin ? "Quản trị viên" : "Người dùng"),
                            if (isMe) 
                              const Text(" (Bạn)", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        
                        // --- LOGIC PHÂN QUYỀN NÚT BẤM ---
                        trailing: _buildTrailingButton(
                          uid: uid, 
                          email: email, 
                          isTargetAdmin: isTargetAdmin, 
                          isMe: isMe
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Tách widget nút bấm ra cho dễ nhìn
  Widget _buildTrailingButton({
    required String uid, 
    required String email, 
    required bool isTargetAdmin, 
    required bool isMe
  }) {
    // TRƯỜNG HỢP 1: LÀ ADMIN
    if (isTargetAdmin) {
      // Nếu là chính mình -> Được quyền tự hủy
      if (isMe) {
        return TextButton.icon(
          onPressed: _confirmResignAdmin,
          icon: const Icon(Icons.exit_to_app, size: 18, color: Colors.redAccent),
          label: const Text("Từ chức", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
          style: TextButton.styleFrom(backgroundColor: Colors.red.shade50),
        );
      } 
      // Nếu là Admin khác -> Chỉ hiện chữ "Admin" (Không đụng vào được)
      else {
        return const Chip(
          label: Text("Admin", style: TextStyle(fontSize: 12, color: Colors.blue)),
          backgroundColor: Colors.transparent,
          side: BorderSide(color: Colors.blue, width: 1),
        );
      }
    }

    // TRƯỜNG HỢP 2: LÀ USER THƯỜNG
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Nút thăng chức
        IconButton(
          icon: const Icon(Icons.arrow_circle_up, color: Colors.green),
          tooltip: "Thăng cấp Admin",
          onPressed: () => _showGrantAdminDialog(uid, email),
        ),
        // Nút xóa (Premium)
        IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.grey),
          tooltip: "Xóa (Premium)",
          onPressed: _showPremiumLock,
        ),
      ],
    );
  }
}