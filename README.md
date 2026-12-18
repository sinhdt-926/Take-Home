# Take-Home — Builder

Bài tập về nhà cho chương trình **VNGGames Launchpad Apprentice**: dựng lại cơ chế cốt lõi của một game puzzle.

- **Dữ liệu màn chơi:** lưu tách rời khỏi code dưới dạng JSON trong `levels/` (thêm file màn mới không cần sửa code).
- **Công cụ kiểm màn:** chạy `godot --headless --path . -s tools/check_levels.gd` để kiểm tra tính hợp lệ và khả năng giải được của các màn.

---

## 1. Bạn chọn game nào, và vì sao?

- **Game chọn:** **Car Match – Traffic Puzzle**.
- **Lý do chọn:** Game xoay quanh cơ chế **match-3 kết hợp khay chứa** — đây là kiểu gameplay gần gũi với một số tựa game puzzle mình từng chơi trước đây nên dễ nắm bắt luật cốt lõi, hình dung rõ vòng lặp chơi và tập trung hoàn thiện bản chơi được trong giới hạn 72 giờ.
- **Hướng thể hiện:** Mình đổi tạo hình từ xe sang **khối kẹo/jelly** vì không đủ thời gian dựng các model 3D phức tạp, nhưng vẫn muốn giữ được cảm giác **juicy** (nảy, biểu cảm, phản hồi sinh động) thay vì chỉ dùng khối hình học đơn điệu.

## 2. Bạn làm được gì, chưa làm được gì?

### Đã làm được

- **Cơ chế cốt lõi đúng luật Car Match:** kiểm tra khối thông ra làn, tìm đường di chuyển ra khay (`RoutePlanner`), khay chứa 7 ô (`Holder`), tự động xóa khi ghép đủ 3 khối cùng màu, đầy đủ trạng thái thắng/thua và chơi lại.
- **Tách dữ liệu màn khỏi code & công cụ kiểm màn:** màn chơi định nghĩa bằng JSON trong `levels/`, kèm script tự kiểm tra màn có giải được hay không (`tools/check_levels.gd`).
- **Trải nghiệm hoàn chỉnh ở mức prototype:** đã có đầy đủ luồng UI (Main Menu, chọn màn, HUD, Settings, màn hình thắng/thua) và hệ thống âm thanh/SFX cơ bản — chưa hướng tới đồ họa trau chuốt nhưng đủ rõ ràng và mượt để chơi thử.

### Chưa làm được / còn hạn chế

- **Lỗi hiển thị:** các khối kẹo vẫn còn bị **răng cưa** khi chuyển động nhấp nhô.
- **Thiếu các booster:** chưa có các công cụ hỗ trợ như **Undo**, **Shuffle**, **Magnet**.
- **Chưa có tutorial cho màn 1:** người chơi mới hiện tự làm quen qua bố cục màn thay vì có hướng dẫn trực quan ngay trong màn đầu.

## 3. Màn 5 khó hơn màn 1 ở chỗ nào? Bạn tăng độ khó bằng cách nào?

### Khác biệt cốt lõi giữa Màn 1 và Màn 5

- **Màn 1 (_Làm quen_):** chỉ có **3 màu, 9 khối** (3 bộ 3) xếp gọn thành 3 hàng tách biệt ngay phía trên khoảng trống lớn. Người chơi nhìn là hiểu luật ngay, chỉ cần bấm lần lượt từ hàng dưới lên mà chưa phải giữ tạm khối khác màu trong khay.
- **Màn 5 (_Mê cung_):** tăng lên **7 màu, 42 khối** (14 bộ 3) — **số màu chạm đúng sức chứa tối đa 7 ô của khay**, đồng thời bị chia khoang bởi **3 tầng rộng 3 ô** . Chỉ cần rút thiếu tính toán vài nước là khay sẽ đầy cứng 7 màu khác nhau; người chơi buộc phải tính trước thứ tự phá cổ chai sao cho màu giữ tạm trong khay khớp với màu sắp lộ ra ở khoang phía trên.

### Cách tăng độ khó qua 5 màn (mỗi màn thêm 1 thử thách mới)

1. **Màn 1 (_Làm quen_ — 3 màu, 9 khối):** làm quen thao tác chạm, lối thoát ra làn và quy tắc ghép 3.
2. **Màn 2 (3 màu, 12 khối):** chia 3 hành lang tường `#` hẹp và trộn màu theo chiều dọc — dạy người chơi **dùng khay 7 ô làm bộ nhớ tạm** để mở đường lấy khối phía sau.
3. **Màn 3 (4 màu, 42 khối):** tăng mạnh quy mô bàn chơi sát làn với các trụ tường xen kẽ — rèn khả năng quản lý khay dài hơi qua nhiều lớp khối.
4. **Màn 4 (6 màu, 45 khối):** chia tầng bằng 2 hàng trụ tường ("song cửa") kèm số màu sát giới hạn khay (6/7) — buộc phải chọn đúng "cửa" để đục thông, tránh kẹt màu lẻ.
5. **Màn 5 (_Mê cung_ — 7 màu, 42 khối):** áp lực tối đa lên khay (7 màu / 7 ô) kết hợp 3 nút thắt cổ chai liên tiếp — đòi hỏi tư duy tính trước nhiều bước.

Tất cả các màn đều được kiểm tra tính hợp lệ và khả năng giải được bằng [check_levels.gd](tools/check_levels.gd) để đảm bảo màn 5 khó nhưng vẫn công bằng.

## 4. Nếu có thêm 1 tuần, bạn làm gì trước tiên?

1. **Mở rộng cơ chế puzzle để tăng chiều sâu thiết kế màn:** bổ sung các yếu tố như **khối ẩn màu (`?`)** và **hầm sinh khối**, giúp tạo nhiều kiểu câu đố đa dạng hơn thay vì chỉ tăng số màu và vật cản.
2. **Bổ sung hệ thống booster:** làm **Undo**, **Shuffle** và **Magnet** để hoàn thiện vòng lặp chiến thuật giống game gốc.
3. **Tinh chỉnh cảm giác điều khiển & hoàn thiện hiển thị:** làm mượt hiệu ứng và hàng đợi animation khi người chơi **tap liên tiếp nhiều khối**, xử lý lỗi răng cưa trên khối kẹo và thêm tutorial ngắn cho màn 1.
