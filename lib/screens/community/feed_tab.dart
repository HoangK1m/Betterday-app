import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'dart:math';
import '../../services/community_service.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class FeedTab extends StatefulWidget {
  final TabController? tabController; // [MỚI] Nhận controller từ cha
  const FeedTab({super.key, this.tabController});

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  final String _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
  final TextEditingController _postController = TextEditingController();
  UserModel? _currentUser;

  @override
  void initState() {
    super.initState();
    CommunityService.instance.seedDuolingoData();
    _loadUser();
  }

  Future<void> _loadUser() async {
    if (_currentUserId.isNotEmpty) {
      final user = await UserService().getUser(_currentUserId);
      if (mounted) setState(() => _currentUser = user);
    }
  }

  void _handleQuickPost() async {
    if (_postController.text.trim().isEmpty) return;
    await CommunityService.instance.createPost(
      content: _postController.text.trim(),
      type: 'tip',
      status: 'pending',
    );
    _postController.clear();
    FocusScope.of(context).unfocus();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Bài viết đã được gửi và đang chờ Admin duyệt!"),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF5F5F7),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,

          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showDraftsDialog(context),
            backgroundColor: Colors.white,
            icon: const Icon(Icons.share, color: Colors.blue),
            label: const Text(
              "Chia sẻ ngay",
              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
            ),
          ),

          body: Column(
            children: [
              _buildSimpleInputArea(),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: CommunityService.instance.getPublicPosts(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError)
                      return const Center(child: Text("Lỗi tải bảng tin"));
                    if (snapshot.connectionState == ConnectionState.waiting)
                      return const Center(child: CircularProgressIndicator());

                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.tips_and_updates_outlined,
                              size: 60,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "Chưa có mẹo nào được chia sẻ",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.only(
                        top: 10,
                        left: 16,
                        right: 16,
                        bottom: 80,
                      ),
                      itemCount: docs.length + 1,
                      itemBuilder: (context, index) {
                        // BÀI GHIM (Index 2)
                        if (index == 2 || (index == docs.length && index < 2)) {
                          return _buildSystemLeaderboardPost(context);
                        }

                        int dataIndex = index;
                        if (index > 2) dataIndex = index - 1;
                        if (dataIndex >= docs.length)
                          return const SizedBox.shrink();

                        final data =
                            docs[dataIndex].data() as Map<String, dynamic>;
                        return _buildPostCard(
                          context,
                          docs[dataIndex].id,
                          data,
                          isDraft: false,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSimpleInputArea() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: _currentUser?.photoURL != null
                ? NetworkImage(_currentUser!.photoURL!)
                : null,
            child: _currentUser?.photoURL == null
                ? const Icon(Icons.person, color: Colors.grey)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _postController,
                decoration: const InputDecoration(
                  hintText: "Bạn có mẹo gì hay muốn chia sẻ không?",
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                maxLines: 1,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _handleQuickPost(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: _handleQuickPost,
            child: CircleAvatar(
              radius: 20,
              backgroundColor: Colors.blue.shade50,
              child: const Icon(Icons.send, color: Colors.blue, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // --- BÀI GHIM HỆ THỐNG (ĐÃ CÓ MÀU NỀN + FIX NÚT BẤM) ---
  Widget _buildSystemLeaderboardPost(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.amber.shade50, // [MỚI] Màu nền vàng nhạt nổi bật
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade200, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white,
                  child: const Icon(Icons.emoji_events, color: Colors.orange),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Hệ thống",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      "Thông báo",
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    "Thăng hạng trên bảng xếp hạng để chứng minh khả năng bạn nhé!",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.workspace_premium,
                  size: 80,
                  color: Colors.orange.withValues(alpha: 0.3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: Colors.amber.shade200),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                // Đổi sang ElevatedButton cho nổi
                onPressed: () {
                  // [FIX] Sử dụng controller được truyền vào để chuyển Tab
                  widget.tabController?.animateTo(0);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blue,
                  elevation: 0,
                  side: const BorderSide(color: Colors.blue, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  "TỚI BẢNG XẾP HẠNG",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- CARD BÀI VIẾT (RANDOM NHIỀU MÀU HƠN) ---
  Widget _buildPostCard(
    BuildContext context,
    String postId,
    Map<String, dynamic> data, {
    required bool isDraft,
  }) {
    Map reactions = data['reactions'] ?? {};
    String? myReactionType = reactions[_currentUserId];
    bool reacted = myReactionType != null;
    String authorId = data['userId'] ?? '';
    bool canDelete = (authorId == _currentUserId) || isDraft;
    String? quote = data['quote'];
    String type = data['type'] ?? 'tip';
    String authorName = data['authorName'] ?? 'Người dùng';
    bool isAdminPost = type == 'admin_announcement';
    // [MỚI] Danh sách màu nền phong phú hơn
    final List<Color> bgColors = [
      // Pastel
      const Color(0xFFE3F2FD), // Blue 50
      const Color(0xFFF3E5F5), // Purple 50
      const Color(0xFFE8F5E9), // Green 50
      const Color(0xFFFFF3E0), // Orange 50
      const Color(0xFFFFEBEE), // Red 50
      const Color(0xFFE0F7FA), // Cyan 50
      const Color(0xFFFCE4EC), // Pink 50
      const Color(0xFFFFF8E1), // Amber 50
      const Color(0xFFE0F2F1), // Teal 50
      const Color(0xFFF1F8E9), // LightGreen 50
      // Pastel mở rộng
      const Color(0xFFEDE7F6), // Deep Purple 50
      const Color(0xFFE1F5FE), // Light Blue 50
      const Color(0xFFF9FBE7), // Lime 50
      const Color(0xFFFBE9E7), // Deep Orange 50
      const Color(0xFFECEFF1), // Blue Grey 50
      // Vibrant nhẹ
      const Color(0xFFD1C4E9), // Purple 100
      const Color(0xFFB3E5FC), // Light Blue 100
      const Color(0xFFA5D6A7), // Green 200
      const Color(0xFFFFCCBC), // Deep Orange 100
      const Color(0xFFFFCDD2), // Red 100
      const Color(0xFFFFF9C4), // Yellow 100
      const Color(0xFFDCEDC8), // LightGreen 100
      // Soft Dark (không quá tối, vẫn hợp UI)
      const Color(0xFFFAFAFA), // Grey 50
      const Color(0xFFF5F5F5), // Grey 100
      const Color(0xFFECEFF1), // BlueGrey 100
    ];

    // [MỚI] Danh sách Icon phong phú hơn
    final List<IconData> decorIcons = [
      // Basic
      Icons.star_rounded,
      Icons.lightbulb_outline,
      Icons.favorite_border,
      Icons.rocket_launch,
      Icons.music_note,
      Icons.pets,
      Icons.cookie,
      Icons.diamond_outlined,
      Icons.local_fire_department,
      Icons.water_drop,
      Icons.wb_sunny,
      Icons.nights_stay,

      // Shapes & Symbols
      Icons.circle,
      Icons.square_rounded,
      Icons.hexagon_outlined,
      Icons.favorite,
      Icons.auto_awesome, // sparkle
      Icons.flash_on,
      Icons.cloud,
      Icons.bubble_chart,

      // Nature
      Icons.eco,
      Icons.grass,
      Icons.park,
      Icons.terrain,
      Icons.local_florist,
      Icons.filter_vintage, // hình hoa 5 cánh
      Icons.spa,
      Icons.ac_unit,
      Icons.beach_access,
      Icons.waterfall_chart,

      // Space & Sci-fi
      Icons.public, // earth
      Icons.star_border,
      Icons.brightness_3, // moon
      Icons.travel_explore,
      Icons.satellite_alt,
      Icons.tag_faces, // biểu tượng gương mặt
      Icons.travel_explore,
      Icons.rocket_launch,
      Icons.public, // hình trái đất
      Icons.satellite_alt,

      // Fun & Lifestyle
      Icons.cake,
      Icons.emoji_emotions,
      Icons.toys,
      Icons.sports_esports,
      Icons.fastfood,
      Icons.local_cafe,
      Icons.icecream,

      // Art & Creative
      Icons.brush,
      Icons.palette,
      Icons.color_lens,
      Icons.camera_alt,
      Icons.movie,
      Icons.mic,

      // Objects
      Icons.key,
      Icons.lock,
      Icons.book,
      Icons.backpack,
      Icons.hourglass_empty,
      Icons.extension, // puzzle
      Icons.star_half, // decoration
    ];

    final random = Random(postId.hashCode);
    Color contentBgColor = bgColors[random.nextInt(bgColors.length)];
    IconData decorIcon = decorIcons[random.nextInt(decorIcons.length)];

    Set<String> topIcons = {};
    reactions.forEach((key, value) {
      if (topIcons.length < 3) topIcons.add(_getReactionEmoji(value));
    });
    // [LOGIC TIÊU ĐỀ ĐƠN GIẢN HÓA]
    Widget titleWidget;
    if (isAdminPost) {
      titleWidget = Row(children: [
         const Text("Admin", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
         if (isDraft) const Text(" (Nháp)", style: TextStyle(color: Colors.grey))
      ]);
    } 
    else if (type == 'tip') {
      // [FIX] Hiển thị: Tên đậm + " đã chia sẻ 1 mẹo" nhạt
      titleWidget = RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 16, color: Colors.black),
          children: [
            TextSpan(text: authorName, style: const TextStyle(fontWeight: FontWeight.bold)),
            const TextSpan(text: " đã chia sẻ 1 mẹo", style: TextStyle(fontWeight: FontWeight.normal, color: Colors.grey)),
            if (isDraft) const TextSpan(text: " (Nháp)", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    } 
    else if (type == 'challenge_complete') {
       titleWidget = RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 16, color: Colors.black),
          children: [
            TextSpan(text: authorName, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (isDraft) const TextSpan(text: " (Nháp)", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }
    else {
      titleWidget = Row(children: [
         Text(authorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black)),
         if (isDraft) const Text(" (Nháp)", style: TextStyle(color: Colors.grey))
      ]);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isAdminPost ? Colors.red.shade200 : Colors.grey.shade200, width: isAdminPost ? 3 : 2), 
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 0, offset: const Offset(0, 4))], 
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: isAdminPost ? Colors.red.shade100 : _getAvatarColor(type),
                  backgroundImage: (!isAdminPost && data['avatarUrl'] != null) ? NetworkImage(data['avatarUrl']) : null,
                  child: isAdminPost 
                      ? const Icon(Icons.campaign, color: Colors.red, size: 24)
                      : (data['avatarUrl'] == null ? Icon(_getAvatarIcon(type), color: Colors.white, size: 20) : null),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleWidget, // [FIX] Dùng tiêu đề gọn
                      if (data['timestamp'] != null)
                        TimeAgoWidget(timestamp: data['timestamp']),
                    ],
                  ),
                ),
                if (canDelete)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () => _confirmDelete(context, postId, isDraft),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(
                minHeight: 100,
              ), // [FIX] Đảm bảo chiều cao tối thiểu
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isAdminPost ? Colors.red.shade50 : contentBgColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  // Icon trang trí góc phải
                  Positioned(
                    right: -10,
                    top: -10,
                    child: Icon(
                      decorIcon,
                      size: 80,
                      color: Colors.black.withValues(alpha: 0.05),
                    ),
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon giữa (nếu cần)
                      if (type != 'user_post' && type != 'tip' && type != 'feedback' && !isAdminPost)
                        Center(child: Padding(padding: const EdgeInsets.only(bottom: 15), child: Icon(type == 'level_up' ? Icons.rocket_launch : (type == 'habit_streak' || type == 'challenge_complete' ? Icons.local_fire_department : Icons.emoji_events), size: 60, color: _getAvatarColor(type)))),
                      
                      // Nội dung chính
                      Text(
                        data['content'] ?? '',
                        style: TextStyle(fontSize: 16, color: Colors.grey[900], height: 1.5, fontWeight: FontWeight.w500),
                      ),
                      
                      // [FIX] TRÍCH DẪN (QUOTE) - STYLE MÀU VÀNG
                      if (quote != null && quote.isNotEmpty && quote != "Tham gia thử thách cộng đồng")
                        Container(
                          margin: const EdgeInsets.only(top: 15),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 255, 255, 255), 
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.orange.shade200, // viền cam nhạt hơn
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.shade50,
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.format_quote_rounded,
                                size: 24,
                                color: Colors.orange.shade800, // icon cam đậm
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  quote,
                                  style: TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: const Color.fromARGB(255, 255, 0, 0),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          Divider(height: 1, color: Colors.grey.shade200),

          // Footer
          if (!isDraft)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => CommunityService.instance.toggleReaction(
                      postId,
                      myReactionType ?? 'like',
                    ),
                    onLongPress: () => _showReactionMenu(context, postId),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: reacted ? Colors.blue.shade50 : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: reacted ? Colors.orange : Colors.blue.shade200,
                          width: 2,
                        ),
                        boxShadow: reacted
                            ? []
                            : [
                                BoxShadow(
                                  color: Colors.blue.shade100,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      child: Row(
                        children: [
                          reacted
                              ? Text(
                                  _getReactionEmoji(myReactionType),
                                  style: const TextStyle(fontSize: 20),
                                )
                              : Icon(
                                  Icons.celebration,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                          const SizedBox(width: 8),
                          Text(
                            reacted
                                ? _getReactionLabel(myReactionType)
                                : "CHÚC MỪNG",
                            style: TextStyle(
                              color: reacted ? Colors.orange : Colors.blue,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (reactions.isNotEmpty)
                    Row(
                      children: [
                        SizedBox(
                          height: 24,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            shrinkWrap: true,
                            itemCount: topIcons.length,
                            itemBuilder: (context, index) => Align(
                              widthFactor: 0.6,
                              child: Text(
                                topIcons.elementAt(index),
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "${reactions.length}",
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

          if (isDraft)
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    CommunityService.instance.publishPost(postId);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Đã chia sẻ thành tích!")),
                    );
                  },
                  icon: const Icon(Icons.share, color: Colors.white),
                  label: const Text(
                    "CHIA SẺ NGAY",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- DIALOG KHO BÀI VIẾT (GIỮ NGUYÊN) ---
  void _showDraftsDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Color(0xFFF5F5F7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Thành tích đạt được",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Thành tích đang chờ chia sẻ:",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: CommunityService.instance.getMyDrafts(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData)
                    return const Center(child: CircularProgressIndicator());
                  final drafts = snapshot.data!.docs;
                  if (drafts.isEmpty)
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            size: 50,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 10),
                          Text(
                            "Chưa có thành tích mới.",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    itemCount: drafts.length,
                    itemBuilder: (context, index) {
                      final data = drafts[index].data() as Map<String, dynamic>;
                      return _buildPostCard(
                        context,
                        drafts[index].id,
                        data,
                        isDraft: true,
                      );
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

  void _confirmDelete(BuildContext context, String postId, bool isDraft) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Xóa bài viết?"),
        content: const Text("Hành động này không thể hoàn tác."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Hủy"),
          ),
          TextButton(
            onPressed: () {
              CommunityService.instance.deletePost(postId);
              Navigator.pop(context);
              if (isDraft) Navigator.pop(context);
            },
            child: const Text("Xóa", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showReactionMenu(BuildContext context, String postId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _emojiBtn(context, postId, 'like', '👍'),
            _emojiBtn(context, postId, 'love', '❤️'),
            _emojiBtn(context, postId, 'fire', '🔥'),
            _emojiBtn(context, postId, 'clap', '👏'),
            _emojiBtn(context, postId, 'haha', '😂'),
          ],
        ),
      ),
    );
  }

  Widget _emojiBtn(
    BuildContext context,
    String postId,
    String type,
    String emoji,
  ) {
    return GestureDetector(
      onTap: () {
        CommunityService.instance.toggleReaction(postId, type);
        Navigator.pop(context);
      },
      child: Text(emoji, style: const TextStyle(fontSize: 32)),
    );
  }

  Color _getAvatarColor(String type) {
    if (type == 'level_up') return Colors.purple.shade100;
    if (type == 'habit_streak') return Colors.orange.shade100;
    if (type == 'system_level') return Colors.green.shade100;
    return Colors.blue.shade100;
  }

  IconData _getAvatarIcon(String type) {
    if (type == 'level_up') return Icons.arrow_upward;
    if (type == 'habit_streak') return Icons.local_fire_department;
    if (type == 'system_level') return Icons.campaign;
    return Icons.person;
  }

  String _getReactionEmoji(String? type) {
    switch (type) {
      case 'love':
        return '❤️';
      case 'fire':
        return '🔥';
      case 'haha':
        return '😂';
      case 'clap':
        return '👏';
      default:
        return '👍';
    }
  }

  String _getReactionLabel(String? type) {
    if (type == null) return "ĐÃ THÍCH";
    switch (type) {
      case 'love':
        return "YÊU THÍCH";
      case 'fire':
        return "CHÁY QUÁ";
      case 'haha':
        return "HAHA";
      case 'clap':
        return "VỖ TAY";
      default:
        return "ĐÃ THÍCH";
    }
  }
}

class TimeAgoWidget extends StatefulWidget {
  final Timestamp timestamp;
  const TimeAgoWidget({super.key, required this.timestamp});
  @override
  State<TimeAgoWidget> createState() => _TimeAgoWidgetState();
}

class _TimeAgoWidgetState extends State<TimeAgoWidget> {
  late Timer _timer;
  late String _timeString;
  @override
  void initState() {
    super.initState();
    _timeString = _formatTime();
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) setState(() => _timeString = _formatTime());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatTime() {
    final diff = DateTime.now().difference(widget.timestamp.toDate());
    if (diff.inSeconds < 60) return "Vừa xong";
    if (diff.inMinutes < 60) return "${diff.inMinutes} phút trước";
    if (diff.inHours < 24) return "${diff.inHours} giờ trước";
    return DateFormat('dd/MM').format(widget.timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _timeString,
      style: TextStyle(color: Colors.grey[500], fontSize: 12),
    );
  }
}
