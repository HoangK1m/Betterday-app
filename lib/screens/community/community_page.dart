import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/user_service.dart';
import '../../services/community_service.dart';
import 'leaderboard_tab.dart';
import 'challenges_tab.dart';
import 'feed_tab.dart';
import '../admin/admin_community_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final String _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

  final Color _primaryColor = const Color(0xFF2196F3);
  final Color _tabBackgroundColor = const Color(0xFF1976D2);
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 2);

    // Gọi các hàm khởi tạo dữ liệu (Chỉ gọi 1 lần khi init)
    if (_currentUserId.isNotEmpty) {
      UserService().getUser(_currentUserId);
      _checkAdmin();
    }
    // Tạo dữ liệu mẫu (Chạy ngầm, không chặn UI)
    CommunityService.instance.seedDuolingoData();
  }
  Future<void> _checkAdmin() async {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .get();
      if (doc.exists && doc.data()?['role'] == 'admin') {
        setState(() => _isAdmin = true);
      }
    }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _primaryColor, // Nền chung là xanh (để khớp với Header)
      appBar: AppBar(
        title: const Text(
          "Cộng đồng",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        backgroundColor: _primaryColor,
        actions: [
          // [MỚI] Nút Admin
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings, color: Colors.white),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminCommunityPage()));
              },
            )
        ],
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // THANH TAB
          Container(
            height: 40,
            margin: const EdgeInsets.fromLTRB(20, 5, 20, 10),
            decoration: BoxDecoration(
              color: _tabBackgroundColor,
              borderRadius: BorderRadius.circular(25),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: _primaryColor,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              tabs: const [
                Tab(text: "Xếp hạng"),
                Tab(text: "Thử thách"),
                Tab(text: "Bảng tin"),
              ],
            ),
          ),

          // NỘI DUNG (Bỏ khung trắng bao quanh để Leaderboard tự lo)
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                const LeaderboardTab(), // Tab này tự có nền xanh/trắng
                const ChallengesTab(), // Tab này tự có nền xám bo góc
                FeedTab(
                  tabController: _tabController,
                ), // Tab này tự có nền xám bo góc
              ],
            ),
          ),
        ],
      ),
    );
  }
}
