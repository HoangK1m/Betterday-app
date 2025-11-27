import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase Auth
import '../../services/auth_service.dart'; // Import AuthService (để gọi hàm logout)
import 'login_page.dart'; 
import 'profile_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  
  // Hàm xử lý khi nhấn vào Header (khi chưa đăng nhập)
  void _handleAuthAction() {
    // Chuyển sang trang Login
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  // Hàm xử lý đăng xuất
  void _handleLogout() async {
    // Gọi service để đăng xuất khỏi Firebase
    await AuthService.instance.logout();
    // Không cần setState vì StreamBuilder sẽ tự động vẽ lại khi phát hiện đã logout
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe thay đổi trạng thái đăng nhập từ Firebase
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Nếu snapshot có dữ liệu user -> Đã đăng nhập
        bool isLoggedIn = snapshot.hasData;
        User? user = snapshot.data;

        // Kiểm tra trạng thái xác thực email
        bool isVerified = user?.emailVerified ?? false;

        // Lấy tên hiển thị (nếu chưa có tên thì lấy email, hoặc cắt từ email)
        String displayName = user?.displayName ?? "Người dùng";
        if (displayName == "Người dùng" && user?.email != null) {
            displayName = user!.email!.split('@')[0]; // Lấy phần trước @
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Cài đặt',
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFFF5F5F7),
            elevation: 0,
          ),
          backgroundColor: const Color(0xFFF5F5F7), // Màu xám nhạt làm nền
          body: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 10),
                
                // 1. HEADER (Thay đổi tùy theo trạng thái đăng nhập)
                GestureDetector(
                  onTap: () async {
                    if (isLoggedIn) {
                      // Chuyển sang trang Profile và đợi kết quả trả về để update lại tên nếu có sửa
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProfilePage()),
                      );
                      setState(() {}); // Refresh lại trang Settings sau khi quay về
                    } else {
                      _handleAuthAction();
                    }
                  }, 
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    child: Row(
                      children: [
                        // --- AVATAR ---
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.grey.shade200,
                              // Hiển thị ảnh từ Firebase nếu có, nếu không thì hiện icon
                              backgroundImage: (isLoggedIn && user?.photoURL != null) 
                                  ? NetworkImage(user!.photoURL!) 
                                  : null,
                              child: isLoggedIn && user?.photoURL == null
                                  ? Text(
                                      displayName.isNotEmpty ? displayName[0].toUpperCase() : "U",
                                      style: const TextStyle(fontSize: 20, color: Colors.blue),
                                    )
                                  : (isLoggedIn ? null : const Icon(Icons.person, size: 40, color: Colors.grey)),
                            ),

                            // Dấu chấm than đỏ (Chỉ hiện khi Đã Login VÀ Chưa xác thực)
                            if (isLoggedIn && !isVerified)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(Icons.error, size: 18, color: Colors.red),
                                ),
                              ),
                          ],
                        ),
                        
                        const SizedBox(width: 15),
                        
                        // --- THÔNG TIN USER ---
                        Expanded(
                          child: isLoggedIn 
                          ? Column( // Đã đăng nhập
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    // Email
                                    Flexible(
                                      child: Text(
                                        user?.email ?? "",
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    // Dòng cảnh báo chưa xác thực
                                    if (!isVerified) ...[
                                      const SizedBox(width: 5),
                                      const Text(
                                        "(Chưa xác thực)",
                                        style: TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold),
                                      ),
                                    ]
                                  ],
                                ),
                              ],
                            )
                          : const Text( // Chưa đăng nhập
                              "Đăng nhập hoặc Đăng ký",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                        ),
                        
                        // Mũi tên
                        const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 10),

                // 2. DANH SÁCH MENU (Group 1)
                Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      _buildMenuItem(Icons.brush, "Giao diện", Colors.blue),
                      _buildDivider(),
                      _buildMenuItem(Icons.access_time_filled, "Ngày & Thời gian", Colors.blue),
                      _buildDivider(),
                      _buildMenuItem(Icons.notifications, "Âm thanh & Thông báo", Colors.blue),
                      _buildDivider(),
                      _buildMenuItem(Icons.widgets, "Tiện ích máy tính", Colors.blue),
                      _buildDivider(),
                      _buildMenuItem(Icons.list, "Chung", Colors.blue),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 3. DANH SÁCH MENU (Group 2 - Thông tin)
                Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      _buildMenuItem(Icons.thumb_up, "Giới thiệu cho bạn bè", Colors.orange),
                      _buildDivider(),
                      _buildMenuItem(Icons.facebook, "Theo dõi chúng tôi", Colors.blueAccent, isSocial: true),
                      _buildDivider(),
                      _buildMenuItem(Icons.bookmark, "Thông tin", Colors.orange),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 4. NÚT ĐĂNG XUẤT (Chỉ hiện khi đã đăng nhập)
                if (isLoggedIn)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                    child: TextButton(
                      onPressed: _handleLogout, 
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text(
                        "Đăng xuất",
                        style: TextStyle(color: Colors.red, fontSize: 16),
                      ),
                    ),
                  ),
                
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      }
    );
  }

  // Widget hỗ trợ tạo dòng menu
  Widget _buildMenuItem(IconData icon, String title, Color iconColor, {bool isSocial = false}) {
    return ListTile(
      leading: isSocial 
        ? Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.facebook, color: Colors.blue), const SizedBox(width: 5),
            const Icon(Icons.camera_alt, color: Colors.pink),
          ])
        : Icon(icon, color: iconColor),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
      onTap: () {},
    );
  }
  
  Widget _buildDivider() {
    return const Divider(height: 1, indent: 60, color: Colors.black12);
  }
}