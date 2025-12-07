import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/community_service.dart';

class ChallengesTab extends StatelessWidget {
  const ChallengesTab({super.key});

  String get _currentUserId => FirebaseAuth.instance.currentUser?.uid ?? "";

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF5F5F7),
        borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: CommunityService.instance.getChallenges(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("Chưa có thử thách nào"));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final challengeId = docs[index].id;
              
              List participants = data['participants'] ?? [];
              bool isJoined = participants.contains(_currentUserId);
              int count = participants.length;
              int completedCount = data['completedCount'] ?? 0;

              // [FIX QUAN TRỌNG] Lấy câu trích dẫn từ dữ liệu Habit do Admin nhập
              String quote = "Cùng nhau tiến bộ mỗi ngày!"; // Mặc định
              if (data['habitData'] != null && data['habitData']['description'] != null) {
                quote = data['habitData']['description'];
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4))],
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Color(data['colorValue'] ?? 0xFF2196F3).withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Text(data['iconCode'] ?? '🏆', style: const TextStyle(fontSize: 28)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(data['title'] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              
                              // Mục tiêu (Subtitle)
                              Text(data['subtitle'] ?? '', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                              
                              const SizedBox(height: 8),
                              
                              // [FIX] Câu trích dẫn nổi bật (Lấy đúng từ Admin)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.orange.shade100)
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.format_quote, size: 16, color: Colors.orange),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        quote,
                                        style: TextStyle(
                                          color: Colors.orange.shade800,
                                          fontStyle: FontStyle.italic,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 10),
                              
                              // Số liệu
                              Row(
                                children: [
                                  const Icon(Icons.people, size: 16, color: Colors.blue),
                                  const SizedBox(width: 4),
                                  Text("$count người tham gia", style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12)),
                                  
                                  const SizedBox(width: 12),
                                  
                                  const Icon(Icons.check_circle, size: 16, color: Colors.green),
                                  const SizedBox(width: 4),
                                  Text("$completedCount đã hoàn thành", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                                ],
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: ElevatedButton(
                        onPressed: isJoined ? null : () async {
                          await CommunityService.instance.joinChallenge(challengeId, data['habitData']);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã tham gia! Vui lòng kiểm tra Thói quen.")));
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isJoined ? Colors.grey.shade300 : const Color(0xFF2196F3),
                          foregroundColor: isJoined ? Colors.grey : Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: isJoined ? 0 : 2,
                        ),
                        child: Text(isJoined ? "ĐÃ THAM GIA" : "THAM GIA NGAY", style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}