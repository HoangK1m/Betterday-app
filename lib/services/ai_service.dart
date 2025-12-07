import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIService {
  static final AIService instance = AIService._internal();
  AIService._internal();

  final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? ''; 

  Future<List<Map<String, dynamic>>> generateHabits(String userGoal) async {
    try {
      final model = GenerativeModel(model: 'gemini-flash-latest', apiKey: _apiKey);

      // [SỬA PROMPT] Yêu cầu chi tiết hơn: Giờ, Ngày, Trích dẫn
      final prompt = '''
        Tôi muốn đạt mục tiêu: "$userGoal".
        Đóng vai chuyên gia, hãy gợi ý 3 THÓI QUEN CỤ THỂ, CÓ THỂ ĐO LƯỜNG để tôi thêm vào lịch trình.
        
        QUY TẮC BẮT BUỘC:
        1. Trả về duy nhất một chuỗi JSON (List object).
        2. Không viết lời dẫn.
        3. Các trường bắt buộc trong JSON:
           - "title": Tên thói quen (Hành động cụ thể. VD: "Đi ngủ lúc 22:00" thay vì "Ngủ sớm").
           - "description": Lợi ích ngắn gọn.
           - "icon": 1 Emoji phù hợp.
           - "time": Giờ gợi ý thực hiện (Định dạng "HH:mm", ví dụ "22:00", "06:30").
           - "targetDays": Số ngày gợi ý để hình thành thói quen này (Ví dụ: 21, 30, 66, 90).
           - "quote": Một câu trích dẫn ngắn truyền động lực liên quan đến thói quen này (Tiếng Việt).
           - "color": Mã màu HEX đại diện (Ví dụ: "0xFF4CAF50").

        Ví dụ JSON:
        [
          {
            "title": "Đọc 5 trang sách",
            "description": "Mở mang kiến thức trước khi ngủ",
            "icon": "📖",
            "time": "21:30",
            "targetDays": 30,
            "quote": "Sách mở ra những chân trời mới.",
            "color": "0xFF2196F3"
          }
        ]
      ''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      
      String? resultText = response.text;
      if (resultText == null) return [];

      resultText = resultText.replaceAll('```json', '').replaceAll('```', '').trim();

      final List<dynamic> jsonList = jsonDecode(resultText);
      return jsonList.map((e) => Map<String, dynamic>.from(e)).toList();
      
    } catch (e) {
      debugPrint("❌ Lỗi AI Service: $e");
      return [];
    }
  }
}