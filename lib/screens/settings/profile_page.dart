import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  User? _currentUser;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshUser(); // Lấy thông tin user mới nhất khi vào trang
  }

  // Hàm làm mới dữ liệu người dùng từ Firebase
  Future<void> _refreshUser() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await user.reload(); // Bắt buộc: Tải lại dữ liệu mới nhất từ server
      setState(() {
        _currentUser = FirebaseAuth.instance.currentUser;
      });
    }
  }

  // --- 1. CHỈNH SỬA BIỆT DANH (Lưu lên Firebase) ---
  void _showEditNameDialog() {
    // Lấy tên hiện tại từ Firebase
    String currentName = _currentUser?.displayName ?? "";
    // [LOGIC MỚI] Nếu tên rỗng, lấy phần đầu email làm mặc định
    if (currentName.isEmpty && _currentUser?.email != null) {
      currentName = _currentUser!.email!.split('@')[0];
    }

    TextEditingController nameController = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Chỉnh sửa biệt danh"),
        content: TextField(
          controller: nameController,
          maxLength: 25,
          inputFormatters: [
            LengthLimitingTextInputFormatter(25),
          ],
          decoration: const InputDecoration(hintText: "Nhập tên hiển thị"),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Đóng dialog trước
              if (nameController.text.trim().isNotEmpty) {
                await _updateNameFirebase(nameController.text.trim());
              }
            },
            child: const Text("Lưu"),
          ),
        ],
      ),
    );
  }

  Future<void> _updateNameFirebase(String newName) async {
    setState(() => _isLoading = true);
    try {
      // Gửi lệnh cập nhật tên lên Firebase
      await _currentUser?.updateDisplayName(newName);
      await _refreshUser(); // Tải lại để thấy tên mới ngay lập tức
      
      // 2. [QUAN TRỌNG] Cập nhật tên trong Firestore (để Bảng xếp hạng thấy)
      if (_currentUser != null) {
        await FirebaseFirestore.instance.collection('users').doc(_currentUser!.uid).update({
          'name': newName,
        });
      }

      await _refreshUser(); // Tải lại dữ liệu local
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Đã cập nhật tên thành công!")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lỗi: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- 2. GỬI EMAIL XÁC THỰC (Gửi thật) ---
  void _handleEmailTap() {
    if (_currentUser == null) return;
    
    // Nếu chưa xác thực thì hiện dialog
    if (!_currentUser!.emailVerified) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Email chưa xác thực"),
          content: Text("Gửi email xác thực đến ${_currentUser!.email}? \n\nSau khi bấm Gửi, hãy kiểm tra hộp thư (kể cả mục Spam)."),
          actions: [
             TextButton(onPressed: () => Navigator.pop(context), child: const Text("Để sau")),
             ElevatedButton(
               onPressed: () async {
                 Navigator.pop(context);
                 await _sendVerificationFirebase();
               }, 
               child: const Text("Gửi"),
             )
          ],
        ),
      );
    } else {
      // Nếu đã xác thực rồi thì thông báo
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Email của bạn đã được xác thực!"), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _sendVerificationFirebase() async {
    try {
      await _currentUser?.sendEmailVerification();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Đã gửi email! Vui lòng kiểm tra hộp thư.")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Gửi mail thất bại. Thử lại sau ít phút."), backgroundColor: Colors.red),
        );
      }
    }
  }

  // --- 3. XÓA TÀI KHOẢN (Xóa thật) ---
  void _showDeleteConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xóa tài khoản?"),
        content: const Text(
          "CẢNH BÁO: Tài khoản sẽ bị xóa vĩnh viễn khỏi hệ thống. Hành động này không thể hoàn tác.",
          style: TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await _deleteAccountFirebase();
            },
            child: const Text("Xóa vĩnh viễn", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccountFirebase() async {
    setState(() => _isLoading = true);
    try {
      String uid = _currentUser!.uid;

      // 1. [MỚI] Xóa dữ liệu trên Firestore TRƯỚC
      // Xóa thông tin user
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      
      // (Tùy chọn) Xóa sạch thói quen và task của user này để dọn rác
      // Nếu bạn đã có Cloud Function làm việc này thì có thể bỏ qua, 
      // nhưng làm ở đây cho chắc chắn cập nhật UI ngay lập tức.
      await _deleteAllUserData(uid);

      // 2. Sau đó mới xóa tài khoản đăng nhập (Auth)
      await _currentUser?.delete();

      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text("Yêu cầu đăng nhập lại"),
              content: const Text("Để bảo mật, bạn cần Đăng xuất và Đăng nhập lại ngay lập tức trước khi xóa tài khoản."),
              actions: [
                TextButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text("Đăng nhập lại ngay"),
                ),
              ],
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Lỗi xóa tài khoản: ${e.message}"), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
       // Lỗi khác
       debugPrint("Lỗi xóa account: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // [MỚI] Hàm phụ trợ để dọn sạch dữ liệu rác của user (Habits, Tasks)
  Future<void> _deleteAllUserData(String uid) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    // 1. Tìm và xóa Habits
    var habits = await firestore.collection('habits').where('userId', isEqualTo: uid).get();
    for (var doc in habits.docs) {
      batch.delete(doc.reference);
    }

    // 2. Tìm và xóa Tasks
    var tasks = await firestore.collection('tasks').where('userId', isEqualTo: uid).get();
    for (var doc in tasks.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // --- Giả lập Avatar ---
  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: 150,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text("Chọn Ảnh đại diện", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildAvatarOption(Icons.camera_alt, "Chụp ảnh"),
                  _buildAvatarOption(Icons.photo_library, "Thư viện"),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildAvatarOption(IconData icon, String label) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tính năng upload ảnh sẽ cập nhật sau!")));
      },
      child: Column(
        children: [
          CircleAvatar(radius: 25, backgroundColor: Colors.blue.shade100, child: Icon(icon, color: Colors.blue)),
          const SizedBox(height: 5),
          Text(label),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    String email = _currentUser?.email ?? "";
    // Logic tìm email dự phòng
    if (email.isEmpty) {
      for (var profile in _currentUser!.providerData) {
        if (profile.email != null && profile.email!.isNotEmpty) {
          email = profile.email!;
          break;
        }
      }
    }
    
    UserInfo? googleInfo;
    try {
      googleInfo = _currentUser?.providerData.firstWhere((info) => info.providerId == 'google.com');
    } catch (e) {
      googleInfo = null;
    }
    
    bool isGoogleLogin = googleInfo != null;
    bool isEmailVerified = isGoogleLogin ? true : (_currentUser?.emailVerified ?? false);
    String googleNameDisplay = "";
    if (googleInfo != null) {
      googleNameDisplay = googleInfo.displayName ?? googleInfo.email ?? "Đã liên kết";
    }

    // [LOGIC MỚI] Hiển thị tên: DisplayName -> Email prefix -> "U"
    String displayName = _currentUser?.displayName ?? "";
    if (displayName.isEmpty && email.isNotEmpty) {
      displayName = email.split('@')[0];
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tài khoản", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context, true), 
        ),
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 10),
              
              // --- GROUP 1: THÔNG TIN CÁ NHÂN ---
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // 1. Ảnh đại diện
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Ảnh đại diện", style: TextStyle(fontSize: 16)),
                          GestureDetector(
                            onTap: _showAvatarPicker,
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Colors.blue.shade100, // [SỬA] Màu nền xanh nhạt
                                  backgroundImage: _currentUser?.photoURL != null 
                                      ? NetworkImage(_currentUser!.photoURL!) 
                                      : null,
                                  child: _currentUser?.photoURL == null
                                      ? Text(
                                          displayName.isNotEmpty ? displayName[0].toUpperCase() : "U",
                                          style: const TextStyle(fontSize: 20, color: Colors.blue),
                                        )
                                      : null,
                                ),
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: const Icon(Icons.camera_alt, size: 12, color: Colors.blue),
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),

                    // 2. Biệt danh
                    _buildProfileItem(
                      title: "Biệt danh", 
                      value: displayName,
                      onTap: _showEditNameDialog,
                      showArrow: true, 
                    ),
                    const Divider(height: 1),

                    // 3. Email [SỬA LỖI OVERFLOW]
                    InkWell(
                      onTap: _handleEmailTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          children: [
                            const Text("Email", style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Flexible(
                                    child: Text(
                                      email, 
                                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                                      overflow: TextOverflow.ellipsis, // Cắt bớt nếu dài
                                      maxLines: 1,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isEmailVerified)
                                    const Icon(Icons.check_circle, color: Colors.green, size: 20)
                                  else
                                    const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text("Chưa xác thực", style: TextStyle(color: Colors.red, fontSize: 11)),
                                        SizedBox(width: 4),
                                        Icon(Icons.error, color: Colors.red, size: 18),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),

                    // 4. Các mục khác
                    _buildProfileItem(title: "Xác minh 2 bước", value: "", onTap: () {}, showArrow: true),
                    const Divider(height: 1),
                    _buildProfileItem(title: "Quản lý thiết bị", value: "", onTap: () {}, showArrow: true),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // --- GROUP 2: LIÊN KẾT ---
              if (googleInfo != null) 
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildProfileItem(
                    title: "Google", 
                    value: googleNameDisplay, 
                    onTap: () {},
                  ),
                ),

              const Spacer(),

              // --- NÚT XÓA ---
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : _showDeleteConfirmDialog,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      backgroundColor: Colors.white,
                    ),
                    child: const Text(
                      "Xóa tài khoản",
                      style: TextStyle(color: Colors.red, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),

          if (_isLoading)
            Container(
              color: Colors.black12,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileItem({
    required String title, 
    required String value, 
    required VoidCallback onTap, 
    bool showArrow = false,
    Widget? customTrailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontSize: 16)),
            Row(
              children: [
                if (value.isNotEmpty)
                  Text(
                    value, 
                    style: TextStyle(
                      color: value == "Chạm để thiết lập" ? Colors.blue : Colors.grey, 
                      fontSize: 16
                    )
                  ),
                const SizedBox(width: 8),
                if (customTrailing != null)
                  customTrailing
                else if (showArrow)
                  const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
              ],
            )
          ],
        ),
      ),
    );
  }
}