# YÊU CẦU PHÁT TRIỂN ỨNG DỤNG HỌC TIẾNG TRUNG (FLUTTER)

Bạn là một Senior Flutter Developer và UI/UX Designer. Nhiệm vụ của bạn là xây dựng một ứng dụng học tiếng Trung chuyên nghiệp (hướng tới chuẩn HSK Sơ cấp) chạy trên Android. 
Ứng dụng sử dụng dữ liệu local (8 file JSON tương ứng 8 bài học) và tích hợp Google Gemini API để chấm điểm thông minh.

Yêu cầu UI/UX: Thiết kế theo phong cách hiện đại, sạch sẽ, gam màu tạo động lực (như Duolingo hoặc Super Chinese). Đặc biệt, UI phải có tính responsive tốt (hỗ trợ layout cho cả điện thoại thường và màn hình gập kích thước lớn).

## 1. TECH STACK & KIẾN TRÚC
- **Framework**: Flutter (Dart).
- **State Management**: Riverpod hoặc Provider (tùy bạn chọn phương án tối ưu nhất).
- **Local Storage**: `shared_preferences` (lưu tiến độ học) hoặc `sqflite` (nếu cần query phức tạp).
- **AI Integration**: Sử dụng package `google_generative_ai` để gọi Gemini 1.5 Flash.
- **Dữ liệu**: Đọc từ thư mục `assets/json/lesson_1.json` -> `lesson_8.json`.

## 2. CẤU TRÚC DỮ LIỆU JSON (MẪU)
Mỗi file JSON có cấu trúc 3 phần:
1. `vocabulary`: [{id, hanzi, pinyin, vietnamese_display, accepted_keywords: [string]}]
2. `sentences`: [{id, vietnamese, hanzi, pinyin_hint}]
3. `test_questions`: [{question_id, type ("multiple_choice" hoặc "typing"), question_text, options: [string], correct_answer, pinyin_hint}]

## 3. FLOW VÀ LOGIC TỪNG MÀN HÌNH

### MÀN HÌNH 1: HOME (DANH SÁCH BÀI HỌC)
- Hiển thị danh sách 8 bài học dạng Grid hoặc List thẻ (Card).
- Mỗi thẻ bài học hiển thị tên bài, thanh tiến trình (ProgressBar) phần trăm hoàn thành.
- Click vào bài học sẽ mở ra màn hình "Chi tiết bài học" gồm 3 Module chính.

### MÀN HÌNH 2: MODULE 1 - TỪ MỚI (FLASHCARD & ACTIVE RECALL)
- **Phase 1 (Flashcard)**: Hiển thị 1 thẻ lớn ở giữa màn hình. Mặt trước là `hanzi` (chữ Hán lớn). Chạm vào thẻ sẽ có animation lật 3D sang mặt sau hiện `pinyin` và `vietnamese_display`. 
  - Bên dưới có 2 nút: "Chưa thuộc" (màu cam/đỏ) và "Đã thuộc" (màu xanh lá). 
- **Phase 2 (Kiểm tra gõ từ)**: Các từ "Đã thuộc" sẽ được đưa vào phần test nhập liệu.
  - Hiển thị `hanzi` + `pinyin`. Có 1 ô TextField yêu cầu nhập nghĩa tiếng Việt.
  - **Logic đối chiếu**: Lấy input người dùng -> `.trim().toLowerCase()`. Kiểm tra xem có chứa (contains) bất kỳ chuỗi nào trong mảng `accepted_keywords` không. Nếu có -> Đúng.

### MÀN HÌNH 3: MODULE 2 - LUYỆN VIẾT CÂU (GEMINI API GRADING)
- Hiển thị đề bài là câu tiếng Việt (`vietnamese`).
- Có 1 nút/icon bóng đèn "Gợi ý Pinyin". Khi bấm vào sẽ hiện dòng `pinyin_hint` mờ.
- Có ô TextField để người dùng gõ câu tiếng Trung (Hanzi).
- Nút "Kiểm tra": Bấm vào sẽ hiện Loading indicator.
- **Logic AI**: Gửi Prompt lên Gemini 1.5 Flash kèm câu gốc và input của user. Ép Gemini trả về JSON format: `{"is_correct": boolean, "score": int, "comment": string}`.
- Hiển thị feedback: Đổi màu UI (Xanh nếu score >= 80, Đỏ nếu < 80) và in dòng `comment` của AI ra màn hình.

### MÀN HÌNH 4: MODULE 3 - BÀI TEST TỔNG HỢP
- Hiển thị tuần tự 15 câu hỏi (dạng PageView). Có thanh tiến trình ở trên cùng.
- **Dạng multiple_choice**: Hiển thị 4 nút bấm. Chọn xong đối chiếu `correct_answer`, tô màu Xanh/Đỏ ngay lập tức rồi mới hiện nút "Câu tiếp theo".
- **Dạng typing**: Ô nhập liệu giống Module 2 (nhưng check chuỗi tuyệt đối, bỏ qua dấu câu, không dùng AI để tối ưu tốc độ).
- Kết thúc 15 câu: Chuyển sang màn hình Result, bắn hiệu ứng Confetti, hiển thị điểm số (Đúng X/15). Lưu tiến độ vào local storage.

## 4. NHIỆM VỤ CỦA BẠN (AI)
1. Viết cấu trúc thư mục (Folder structure) đề xuất cho dự án Flutter này.
2. Viết các Model Class (Dart) hỗ trợ parse JSON từ cấu trúc trên (dùng `json_serializable` hoặc parse tay tối ưu).
3. Viết code giao diện (UI) cho Màn hình Home và Module 1 (Flashcard + Input). Bố cục cần tối ưu cả không gian hiển thị rộng khi thiết bị mở màn hình gập.
4. Viết Service Class xử lý việc gọi Gemini API với cơ chế parse JSON an toàn.

Hãy viết code thật Clean, phân tách UI và Logic rõ ràng. Bắt đầu với bước 1 và 2 trước!