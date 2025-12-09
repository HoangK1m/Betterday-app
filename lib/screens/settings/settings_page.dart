import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../../models/user_model.dart';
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
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        bool isLoggedIn = snapshot.hasData;
        User? authUser = snapshot.data;

        if (!isLoggedIn || authUser == null) {
          return _buildSettingsLayout(
            context,
            user: null,
            firestoreUser: null,
            isAdmin: false,
            isLoggedIn: false,
          );
        }

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(authUser.uid)
              .snapshots(),
          builder: (context, firestoreSnapshot) {
            bool isAdmin = false;
            UserModel? firestoreUser;

            if (firestoreSnapshot.hasData &&
                firestoreSnapshot.data != null &&
                firestoreSnapshot.data!.exists) {
              final data =
                  firestoreSnapshot.data!.data() as Map<String, dynamic>;
              if (data['role'] == 'admin') isAdmin = true;

              try {
                firestoreUser = UserModel.fromMap(data);
              } catch (e) {
                // ignore error
              }
            }

            return _buildSettingsLayout(
              context,
              user: authUser,
              firestoreUser: firestoreUser,
              isAdmin: isAdmin,
              isLoggedIn: true,
            );
          },
        );
      },
    );
  }

  Widget _buildSettingsLayout(
    BuildContext context, {
    User? user,
    UserModel? firestoreUser,
    required bool isAdmin,
    required bool isLoggedIn,
  }) {
    String email = user?.email ?? "";
    if (isLoggedIn && email.isEmpty) {
      for (var profile in user!.providerData) {
        if (profile.email != null && profile.email!.isNotEmpty) {
          email = profile.email!;
          break;
        }
      }
    }

    bool isGoogle =
        user?.providerData.any((info) => info.providerId == 'google.com') ??
        false;
    bool isVerified = isGoogle ? true : (user?.emailVerified ?? false);

    // Lấy cấp độ
    int level = firestoreUser?.level ?? 1;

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

            // HEADER PROFILE
            GestureDetector(
              onTap: () async {
                if (isLoggedIn) {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfilePage(),
                    ),
                  );
                  setState(() {});
                } else {
                  _handleAuthAction();
                }
              },
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    // AVATAR
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage:
                              (isLoggedIn && user?.photoURL != null)
                              ? NetworkImage(user!.photoURL!)
                              : null,
                          child: isLoggedIn && user?.photoURL == null
                              ? Text(
                                  displayName.isNotEmpty
                                      ? displayName[0].toUpperCase()
                                      : "U",
                                  style: const TextStyle(
                                    fontSize: 20,
                                    color: Colors.blue,
                                  ),
                                )
                              : (isLoggedIn
                                    ? null
                                    : const Icon(
                                        Icons.person,
                                        size: 40,
                                        color: Colors.grey,
                                      )),
                        ),
                        if (isLoggedIn && !isVerified)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Icon(
                              Icons.error,
                              size: 18,
                              color: Colors.red,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 15),

                    // INFO
                    Expanded(
                      child: isLoggedIn
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Tên + Huy hiệu
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  children: [
                                    Text(
                                      displayName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    // [CHỈNH SỬA] Huy hiệu Admin (Xanh dương)
                                    if (isAdmin)
                                      const Icon(
                                        Icons.verified,
                                        color: Colors.blue,
                                        size: 20,
                                      ),
                                    // [CHỈNH SỬA] Huy hiệu Level (Vàng cam - Không khung)
                                    Container(
                                      margin: const EdgeInsets.only(left: 5),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getLevelColor(
                                          level,
                                        ).withOpacity(0.1), // Nền nhạt
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _getLevelColor(level),
                                          width: 1,
                                        ), // Viền đậm
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _getLevelIconData(level),
                                            color: _getLevelColor(level),
                                            size: 16,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            "Lv.$level",
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: _getLevelColor(level),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        email,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (!isVerified) ...[
                                      const SizedBox(width: 5),
                                      const Text(
                                        "(Chưa xác thực)",
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            )
                          : const Text(
                              "Đăng nhập hoặc Đăng ký",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: Colors.grey,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ... (Phần Menu giữ nguyên như cũ)
            if (isAdmin)
              Column(
                children: [
                  Container(
                    color: Colors.white,
                    child: _buildMenuItem(
                      Icons.admin_panel_settings,
                      "Quản lý tài khoản (Admin)",
                      Colors.redAccent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ManageUsersPage(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),

            Container(
              color: Colors.white,
              child: Column(
                children: [
                  _buildMenuItem(Icons.brush, "Giao diện", Colors.blue),
                  _buildDivider(),
                  _buildMenuItem(
                    Icons.access_time_filled,
                    "Ngày & Thời gian",
                    Colors.blue,
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    Icons.notifications,
                    "Âm thanh & Thông báo",
                    Colors.blue,
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    Icons.widgets,
                    "Tiện ích máy tính",
                    Colors.blue,
                  ),
                  _buildDivider(),
                  _buildMenuItem(Icons.list, "Chung", Colors.blue),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  _buildMenuItem(
                    Icons.thumb_up,
                    "Giới thiệu cho bạn bè",
                    Colors.orange,
                  ),
                  _buildDivider(),
                  _buildMenuItem(
                    Icons.facebook,
                    "Theo dõi chúng tôi",
                    Colors.blueAccent,
                    isSocial: true,
                  ),
                  _buildDivider(),
                  _buildMenuItem(Icons.bookmark, "Thông tin", Colors.orange),
                ],
              ),
            ),

            const SizedBox(height: 10),
            if (isLoggedIn)
              Container(
                width: double.infinity,
                child: TextButton(
                  onPressed: _handleLogout,
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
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

  Widget _buildMenuItem(
    IconData icon,
    String title,
    Color iconColor, {
    bool isSocial = false,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: isSocial
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.facebook, color: Colors.blue),
                const SizedBox(width: 5),
                const Icon(Icons.camera_alt, color: Colors.pink),
              ],
            )
          : Icon(icon, color: iconColor),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: Colors.grey,
      ),
      onTap: onTap ?? () {},
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 60, color: Colors.black12);
  }

  Color _getLevelColor(int level) {
    if (level <= 2)
      return Colors.lightGreenAccent; // Mới bắt đầu → nổi bật, ấm áp
    if (level <= 4) return Colors.cyanAccent; // Cấp thấp → tươi sáng, năng động
    if (level <= 5) return Colors.deepOrangeAccent; // Cấp trung → tươi mát
    if (level <= 6)
      return Colors.amberAccent; // Cấp khá → uyển chuyển, đáng tin
    if (level <= 7) return Colors.pink; // Cấp cao → ổn định, trưởng thành
    if (level <= 8)
      return Colors.purpleAccent; // Cấp rất cao → quý phái, nổi bật
    if (level <= 9) return Colors.red; // Cấp sắp tối đa → mạnh mẽ, quyết liệt
    return Colors.black; // Cấp tối đa → vàng rực rỡ, cao quý
  }

  IconData _getLevelIconData(int level) {
    if (level <= 2) return Icons.spa; // Biểu tượng cây/lá → khởi đầu, tươi mới
    if (level <= 4)
      return Icons.local_fire_department; // Lửa → năng lượng, động lực
    if (level <= 6) return Icons.emoji_events; // Cúp → đạt thành tích
    if (level <= 8) return Icons.star; // Ngôi sao → nổi bật, xuất sắc
    return Icons.workspace_premium; // Huy chương vàng → cao quý, tối đa
  }
}
