import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class LeaderboardTab extends StatefulWidget {
  const LeaderboardTab({super.key});

  @override
  State<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends State<LeaderboardTab> {
  final String _currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
  final Color _primaryColor = const Color(0xFF2196F3);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UserModel>>(
      stream: UserService().getTopUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }

        List<UserModel> users = snapshot.data ?? [];
        final top3 = users.take(3).toList();
        final rest = users.length > 3 ? users.sublist(3) : <UserModel>[];

        int myRank = 0;
        UserModel? myData;
        for (int i = 0; i < users.length; i++) {
          if (users[i].id == _currentUserId) {
            myRank = i + 1;
            myData = users[i];
            break;
          }
        }

        return Stack(
          children: [
            Column(
              children: [
                SizedBox(
                  height: 360, 
                  child: top3.isEmpty 
                      ? const Center(child: Text("Chưa có dữ liệu", style: TextStyle(color: Colors.white)))
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          child: _buildPodium(top3),
                        ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
                    ),
                    child: rest.isEmpty
                        ? Center(child: Text("Chưa có ai ở hạng 4+", style: TextStyle(color: Colors.grey[400])))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 25, 20, 100),
                            itemCount: rest.length,
                            separatorBuilder: (c, i) => const SizedBox(height: 15),
                            itemBuilder: (context, index) => _buildRankItem(rest[index], index + 4),
                          ),
                  ),
                ),
              ],
            ),
            if (myData != null)
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: _buildMyRankBar(myData, myRank),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPodium(List<UserModel> top3) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: top3.length >= 2 ? _buildPodiumUser(top3[1], 2) : const SizedBox()), 
        Expanded(flex: 1, child: top3.isNotEmpty ? _buildPodiumUser(top3[0], 1) : const SizedBox()), 
        Expanded(child: top3.length >= 3 ? _buildPodiumUser(top3[2], 3) : const SizedBox()), 
      ],
    );
  }

  Widget _buildPodiumUser(UserModel user, int rank) {
    bool isFirst = rank == 1;
    double avatarSize = isFirst ? 80 : 65;
    double blockHeight = isFirst ? 140 : (rank == 2 ? 120 : 80); 
    
    Color rankColor;
    if (rank == 1) rankColor = const Color(0xFFFFD700);
    else if (rank == 2) rankColor = const Color(0xFFC0C0C0);
    else rankColor = const Color(0xFFCD7F32);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 5.0),
          child: Icon(Icons.emoji_events, color: rankColor, size: isFirst ? 36 : 30),
        ),
        SizedBox(height: isFirst ? 145 : 130), 
        Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none, 
          children: [
            Container(
              width: double.infinity,
              height: blockHeight,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                "$rank", 
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 60,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Positioned(
              bottom: blockHeight + 5, 
              left: 0, right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: rankColor, width: 3),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))]
                    ),
                    child: CircleAvatar(
                      radius: avatarSize / 2,
                      backgroundColor: Colors.white,
                      backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
                      child: user.photoURL == null
                          ? Text(_getInitials(user.name), style: TextStyle(fontSize: isFirst ? 24 : 18, color: _primaryColor, fontWeight: FontWeight.bold))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        Text(
                          user.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                          style: TextStyle(color: rankColor, fontWeight: FontWeight.bold, fontSize: 13, shadows: [Shadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 4)]),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLevelBadge(user.level),
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.blueAccent.shade700, borderRadius: BorderRadius.circular(4)),
                        child: Text("${user.points} XP", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRankItem(UserModel user, int rank) {
    bool isMe = _currentUserId.isNotEmpty && user.id == _currentUserId;
    return Container(
      decoration: BoxDecoration(
        color: isMe ? Colors.blue.shade50 : Colors.white, 
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 2))],
        border: Border.all(color: isMe ? Colors.blue.shade100 : Colors.grey.shade100),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            alignment: Alignment.center,
            child: Text("$rank", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[600], fontSize: 14)),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
            child: user.photoURL == null ? Text(_getInitials(user.name), style: TextStyle(color: _primaryColor, fontWeight: FontWeight.bold)) : null,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(user.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isMe ? _primaryColor : Colors.black87), overflow: TextOverflow.ellipsis)),
                    if (isMe) ...[const SizedBox(width: 4), const Text("(Bạn)", style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold))],
                    const SizedBox(width: 6),
                    _buildLevelBadge(user.level),
                  ],
                ),
                Text("${user.points} XP", style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyRankBar(UserModel user, int rank) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 15, offset: const Offset(0, -5))],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Row(
        children: [
           Container(
             width: 40, height: 40,
             alignment: Alignment.center,
             decoration: BoxDecoration(color: _primaryColor, shape: BoxShape.circle),
             child: Text(rank > 0 ? "$rank" : "-", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
           ),
           const SizedBox(width: 15),
           CircleAvatar(
             radius: 22,
             backgroundColor: Colors.grey.shade200,
             backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
             child: user.photoURL == null ? Text(_getInitials(user.name), style: TextStyle(color: _primaryColor, fontWeight: FontWeight.bold)) : null,
           ),
           const SizedBox(width: 15),
           Expanded(
             child: Column(
               mainAxisAlignment: MainAxisAlignment.center,
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Row(
                   children: [
                     Flexible(child: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis)),
                     const SizedBox(width: 4),
                     const Text("(Bạn)", style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                     const SizedBox(width: 8),
                     _buildLevelBadge(user.level),
                   ],
                 ),
                 Text("${user.points} XP", style: TextStyle(color: _primaryColor, fontWeight: FontWeight.w600, fontSize: 13)),
               ],
             ),
           ),
           const Icon(Icons.arrow_upward, color: Colors.green),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return "U";
    if (name.trim().isEmpty) return "U";
    return name.trim()[0].toUpperCase();
  }

  Widget _buildLevelBadge(int level) {
    Color levelColor = _getLevelColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: levelColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4), border: Border.all(color: levelColor, width: 1)),
      child: Row(
        children: [
          Icon(_getLevelIconData(level), color: levelColor, size: 12),
          const SizedBox(width: 2),
          Text("Lv.$level", style: TextStyle(color: levelColor, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Color _getLevelColor(int level) {
    if (level <= 2) return Colors.lightGreenAccent;     // Mới bắt đầu → nổi bật, ấm áp
    if (level <= 4) return Colors.cyanAccent;           // Cấp thấp → tươi sáng, năng động
    if (level <= 5) return Colors.deepOrangeAccent;           // Cấp trung → tươi mát
    if (level <= 6) return Colors.amberAccent;           // Cấp khá → uyển chuyển, đáng tin
    if (level <= 7) return Colors.pink;                 // Cấp cao → ổn định, trưởng thành
    if (level <= 8) return Colors.purpleAccent;         // Cấp rất cao → quý phái, nổi bật
    if (level <= 9) return Colors.red;            // Cấp sắp tối đa → mạnh mẽ, quyết liệt
    return Colors.black;                                // Cấp tối đa → vàng rực rỡ, cao quý
  }

  IconData _getLevelIconData(int level) {
    if (level <= 2) return Icons.spa;                   // Biểu tượng cây/lá → khởi đầu, tươi mới
    if (level <= 4) return Icons.local_fire_department; // Lửa → năng lượng, động lực
    if (level <= 6) return Icons.emoji_events;          // Cúp → đạt thành tích
    if (level <= 8) return Icons.star;                  // Ngôi sao → nổi bật, xuất sắc
    return Icons.workspace_premium;                     // Huy chương vàng → cao quý, tối đa
  }
}