import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart'; 
import '../../services/auth_service.dart'; 
import 'login_page.dart'; 
import 'profile_page.dart';
import '../admin/manage_users_page.dart'; 

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  
  void _handleAuthAction() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  void _handleLogout() async {
    await AuthService.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    // STREAM 1: LẮNG NGHE TRẠNG THÁI ĐĂNG NHẬP (AUTH)
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        bool isLoggedIn = snapshot.hasData;
        User? user = snapshot.data;

        // Nếu chưa đăng nhập, hiển thị giao diện cơ bản
        if (!isLoggedIn || user == null) {
           return _buildSettingsLayout(
             context, 
             user: null, 
             isAdmin: false, 
             isLoggedIn: false
           );
        }

        // STREAM 2: NẾU ĐÃ ĐĂNG NHẬP -> LẮNG NGHE VAI TRÒ TỪ FIRESTORE
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
          builder: (context, firestoreSnapshot) {
            
            // Mặc định không phải admin
            bool isAdmin = false;

            // Kiểm tra dữ liệu Firestore
            if (firestoreSnapshot.hasData && firestoreSnapshot.data != null && firestoreSnapshot.data!.exists) {
              final data = firestoreSnapshot.data!.data() as Map<String, dynamic>?;
              if (data != null && data['role'] == 'admin') {
                isAdmin = true;
              }
            }

            // Gọi hàm dựng giao diện với thông tin Admin đã lấy được
            return _buildSettingsLayout(
              context, 
              user: user, 
              isAdmin: isAdmin, 
              isLoggedIn: true
            );
          },
        );
      }
    );
  }

  // Tách hàm build giao diện ra để code gọn hơn
  Widget _buildSettingsLayout(BuildContext context, {User? user, required bool isAdmin, required bool isLoggedIn}) {
        // --- LOGIC XỬ LÝ THÔNG TIN HIỂN THỊ ---
        String email = user?.email ?? "";
        if (isLoggedIn && email.isEmpty) {
          for (var profile in user!.providerData) {
            if (profile.email != null && profile.email!.isNotEmpty) {
              email = profile.email!;
              break;
            }
          }
        }

        bool isGoogle = user?.providerData.any((info) => info.providerId == 'google.com') ?? false;
        bool isVerified = isGoogle ? true : (user?.emailVerified ?? false);

        String displayName = user?.displayName ?? "Người dùng";
        if (displayName == "Người dùng" && email.isNotEmpty) {
            displayName = email.split('@')[0]; 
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
          backgroundColor: const Color(0xFFF5F5F7), 
          body: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 10),
                
                // 1. HEADER PROFILE
                GestureDetector(
                  onTap: () async {
                    if (isLoggedIn) {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProfilePage()),
                      );
                      setState(() {}); 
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

                            if (isLoggedIn && !isVerified)
                              Positioned(
                                right: 0, bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: Colors.white, shape: BoxShape.circle,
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
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // TÊN + HUY HIỆU ADMIN
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        displayName,
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    // [NEW] HIỂN THỊ ICON ADMIN NẾU LÀ ADMIN
                                    if (isAdmin) ...[
                                      const SizedBox(width: 6),
                                      const Icon(Icons.verified, color: Colors.blue, size: 20), // Icon tích xanh
                                      const SizedBox(width: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade50,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Colors.blue.shade200)
                                        ),
                                        child: const Text("Admin", style: TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.bold)),
                                      )
                                    ]
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        email, 
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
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
                          : const Text(
                              "Đăng nhập hoặc Đăng ký",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                        ),
                        
                        const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 10),

                // [NEW] MENU DÀNH RIÊNG CHO ADMIN
                if (isAdmin)
                  Column(
                    children: [
                      Container(
                        color: Colors.white,
                        child: Column(
                          children: [
                            _buildMenuItem(
                              Icons.admin_panel_settings, 
                              "Quản lý tài khoản (Admin)", 
                              Colors.redAccent,
                              onTap: () {
                                Navigator.push(
                                  context, 
                                  MaterialPageRoute(builder: (context) => const ManageUsersPage())
                                );
                              }
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),

                // 2. MENU Group 1...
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
                // 3. MENU Group 2...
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
                // 4. Logout Button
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
                      child: const Text("Đăng xuất", style: TextStyle(color: Colors.red, fontSize: 16)),
                    ),
                  ),
                
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
  }

  // Cập nhật hàm này để nhận sự kiện onTap
  Widget _buildMenuItem(IconData icon, String title, Color iconColor, {bool isSocial = false, VoidCallback? onTap}) {
    return ListTile(
      leading: isSocial 
        ? Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.facebook, color: Colors.blue), const SizedBox(width: 5),
            const Icon(Icons.camera_alt, color: Colors.pink),
          ])
        : Icon(icon, color: iconColor),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
      onTap: onTap ?? () {},
    );
  }
  
  Widget _buildDivider() {
    return const Divider(height: 1, indent: 60, color: Colors.black12);
  }
}