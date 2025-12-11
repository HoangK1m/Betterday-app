
-----

# 🌞 BetterDay - Quản lý & Cải thiện Thói quen

**BetterDay** là ứng dụng di động đa nền tảng (Flutter) giúp người dùng xây dựng thói quen tốt, quản lý thời gian hiệu quả thông qua Ma trận Eisenhower, và kết nối với cộng đồng để cùng nhau phát triển.

Với thông điệp *"Mỗi ngày tốt hơn 1%"*, ứng dụng kết hợp giữa kỷ luật cá nhân, gamification (trò chơi hóa) và sức mạnh cộng đồng.

## ✨ Tính năng nổi bật

### 1\. 📅 Quản lý Thói quen (Habit Tracker)

  * **Theo dõi linh hoạt:** Hỗ trợ lặp lại hàng ngày, theo thứ trong tuần (T2, T4, T6...) hoặc theo chu kỳ (ví dụ: 3 ngày/lần).
  * **Thống kê chi tiết:** Biểu đồ Heatmap (giống Github), thống kê theo tuần/tháng.
  * **Dọn dẹp thông minh:** Tự động dọn dẹp các thói quen cũ đã hoàn thành mục tiêu để danh sách luôn gọn gàng.
  * **Kho mẫu đa dạng:** Hàng chục mẫu thói quen có sẵn theo chủ đề (Sức khỏe, Học tập, Cuộc sống...).

### 2\. 🤖 Tích hợp AI (Gemini)

  * **Gợi ý thông minh:** Sử dụng Google Gemini AI để đề xuất lộ trình thói quen cá nhân hóa dựa trên mục tiêu của người dùng (VD: "Tôi muốn giảm cân" -\> AI gợi ý lịch tập, ăn uống kèm trích dẫn động lực).

### 3\. ✅ Quản lý Nhiệm vụ (Ma trận Eisenhower)

  * **Phân loại ưu tiên:** Tự động sắp xếp công việc vào 4 ô dựa trên độ khẩn cấp và quan trọng:
    1.  🔥 **Làm ngay** (Khẩn cấp & Quan trọng)
    2.  📅 **Dự định** (Quan trọng nhưng chưa gấp)
    3.  🗣️ **Giao việc** (Gấp nhưng không quan trọng)
    4.  🗑️ **Làm sau** (Không gấp, không quan trọng)
  * **Thao tác nhanh:** Chọn ngày giờ, đặt lời nhắc, lặp lại nhiệm vụ.

### 4\. 🌏 Cộng đồng & Gamification

  * **Bảng xếp hạng (Leaderboard):** Thi đua điểm số (XP), cấp độ với người dùng khác.
  * **Thử thách (Challenges):** Tham gia các thử thách chung (VD: "21 ngày dậy sớm") để chia sẻ thành tích.
  * **Bảng tin (Feed):** Chia sẻ thành tích, mẹo hay và thả tim/reaction bài viết.
  * **Hệ thống cấp độ:** Tích điểm XP để lên cấp, mở khóa Icon cấp độ đặc biệt.

### 5\. 🔔 Hệ thống Thông báo (Smart Notifications)

  * **Nhắc nhở chuẩn xác:** Đặt lịch thông báo chính xác theo giờ và ngày (Hỗ trợ Android 12+ Exact Alarm).
  * **Tự động điều chỉnh:**
      * Hoàn thành thói quen -\> Hủy thông báo hôm nay.
      * Bỏ hoàn thành -\> Tự động đặt lại lịch nhắc.

### 6\. 🛡️ Quản trị viên (Admin Panel)

  * Quản lý người dùng (Cấp quyền).
  * Quản lý kho mẫu thói quen (Thêm/Sửa/Xóa).
  * Quản lý các bài chia sẻ mẹo của người dùng.
  * Đăng thông báo hệ thống lên bảng tin cộng đồng.
  * Quản lý và reset các thử thách.

-----

## 🛠️ Công nghệ sử dụng

  * **Framework:** [Flutter](https://flutter.dev/) (Dart)
  * **Backend:** [Firebase](https://firebase.google.com/)
      * Authentication (Email/Password, Google Sign-In)
      * Cloud Firestore (NoSQL Database)
      * Firebase Storage (Lưu ảnh đại diện - *Future update*)
  * **AI:** [Google Generative AI](https://www.google.com/search?q=https://pub.dev/packages/google_generative_ai) (Gemini API)
  * **Local Storage & Notification:**
      * `flutter_local_notifications`
      * `timezone`
  * **UI/Charts:**
      * `fl_chart`
      * `google_fonts` (Poppins)

-----

## 🚀 Hướng dẫn Cài đặt & Chạy dự án

### Yêu cầu tiên quyết

  * Flutter SDK (Phiên bản mới nhất, tương thích Dart 3.0+)
  * Tài khoản Firebase
  * API Key từ Google AI Studio (Gemini)

### Bước 1: Clone dự án

```bash
git clone https://github.com/voloi04/betterday_app.git
cd betterday_app
```

### Bước 2: Cài đặt thư viện

```bash
flutter pub get
```

### Bước 3: Cấu hình Môi trường (.env)

Tạo file `.env` ở thư mục gốc và thêm API Key của bạn:

```env
GEMINI_API_KEY=YOUR_API_KEY_HERE
```

### Bước 4: Cấu hình Firebase

1.  Tạo project trên Firebase Console.
2.  Thêm ứng dụng Android/iOS.
3.  Tải file `google-services.json` (Android) và `GoogleService-Info.plist` (iOS) vào thư mục tương ứng.
4.  Bật **Authentication** (Email/Password, Google).
5.  Tạo **Firestore Database**.

### Bước 5: Cấu hình Android (Quan trọng)

Do sử dụng các thư viện mới, cần bật `Core Library Desugaring` trong `android/app/build.gradle`:

```gradle
android {
    compileOptions {
        coreLibraryDesugaringEnabled true
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }
}

dependencies {
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'
}
```

### Bước 6: Chạy ứng dụng

```bash
flutter run
```

-----

## 📂 Cấu trúc thư mục

```
lib/
├── main.dart                  # Điểm khởi đầu (AuthGate)
├── firebase_options.dart      # Cấu hình Firebase
├── models/                    # Data Models (User, Habit, Task)
├── services/                  # Logic xử lý (API, Firebase, Notification)
│   ├── ai_service.dart        # Kết nối Gemini
│   ├── auth_service.dart      # Đăng nhập/Đăng ký
│   ├── habit_service.dart     # CRUD Thói quen
│   ├── task_service.dart      # CRUD Nhiệm vụ
│   ├── user_service.dart      # User Profile & Gamification
│   ├── notification_service.dart # Xử lý thông báo đẩy
│   └── ...
├── screens/                   # Giao diện người dùng
│   ├── admin/                 # Trang quản trị
│   ├── community/             # Bảng tin, BXH, Thử thách
│   ├── eisenhower/            # Ma trận nhiệm vụ
│   ├── habit/                 # Quản lý thói quen
│   ├── settings/              # Cài đặt & Profile
│   ├── statistics/            # Biểu đồ thống kê
│   └── today/                 # Màn hình chính "Hôm nay"
└── ...
```


-----

## 🤝 Đóng góp

Mọi đóng góp đều được hoan nghênh\! Nếu bạn tìm thấy lỗi hoặc muốn đề xuất tính năng mới:

Liên hệ: 17vovanloi@gmail.com

-----

**BetterDay** - Xây dựng phiên bản tốt hơn của chính bạn, ngay hôm nay\!