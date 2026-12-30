# Alpha 0.7.0 • Bàn giao cho Codex và Gemini

Nhánh `qa/claude-master060`, thư mục `TITAN_MASTER060`. Chưa gộp `master`, chưa đẩy lên mạng, chưa phát hành, chưa tải gì lên Roblox.

Đọc theo việc: vật lộn, hư hại, quái và trùm ở `CLAUDE_070_COMBAT.md`; phi công ở `CLAUDE_070_PILOT.md`; cửa trời ở `CLAUDE_070_DEPLOYMENT.md`; động tác ở `CLAUDE_070_ANIMATION.md`; camera, phòng tập, xem mẫu ở `CLAUDE_070_CAMERA.md`; kiểm thử ở `CLAUDE_070_TESTS.md`.

## Không đổi

RemoteEvent `Command` và `Frame`, thứ tự tham số, epoch, số thứ tự lệnh, Reactor, hai ghế, kinh tế, phần thưởng, DataStore. Không trường cũ nào bị xóa hay đổi tên. `CombatWorld` chỉ thêm loại sự kiện.

## Trường mới trong frame (chỉ thêm)

| Trường | Ý nghĩa |
|---|---|
| `s.city` | Nhà không còn nguyên. Đọc bằng `Blocks.read` |
| `s.clash` | Sự kiện va chạm 2,5 giây gần nhất, mỗi dòng một số riêng. Đọc bằng `Blocks.heard` |
| `m.toss`, `m.tossX`, `m.tossZ` | Cú quật đang chuẩn bị và hướng |
| `m.form` | Thế đánh máy chủ chọn theo tình huống. Rỗng là đòn thường |
| `e.tender`, `e.tenderUntil` | Chỗ trùm đang lộ sau đòn lớn: 2 chân, 3 đuôi |
| `s.course`, `s.level`, `s.done`, `s.last` | Phòng tập: bài, cấp, số lần đúng, sát thương đòn cuối |
| `m.riposte` | Đòn đang ra là đòn trả sau khi đỡ đúng lúc |

Lệnh mới trên kênh `Command`: `Course` và `Level`, chỉ có tác dụng ở nhiệm vụ 9.

Tùy chọn mới ở cuối `Record.options`: vị trí 8 `sense`, 9 `rumble`, 10 `side`. Thứ tự này là hợp đồng giữa máy chủ và client, chỉ được thêm vào cuối. Hồ sơ cũ thiếu ba trường này sẽ lấy mặc định.

## Luật trận có đổi, cần Codex duyệt

1. Nhà là vật cản thật đối với thân robot và Kaiju. Đạn và cú đấm vẫn bỏ qua nhà.
2. Quật, húc ép và va tường gây sát thương do máy chủ tính. Tường không bao giờ giết phi công.
3. Quái chọn đòn theo khoảng cách, chi hỏng, nước và nhà sập.
4. Trùm lộ chân hoặc đuôi 3 giây sau đòn lớn, đánh vào đó mạnh hơn 22%.
5. Phòng tập có thể đổi bài. Nhiệm vụ 9 vẫn không trả thưởng.

Bot cân bằng: người mới thắng 42 trên 48 trận (trước đợt này 43), hai mức kia thắng hết. Chưa có số liệu người thật.

## Nhờ Codex

1. Chạy Dual hai máy khách trong Studio: hold G, mất kết nối lúc đang ghì, đấu lại.
2. Ghép thế giới của Gemini rồi gọi `CombatWorld.attach`. Mẫu lệnh ở `CLAUDE_070_COMBAT.md`.
3. Muốn máy chủ dùng nhà của Gemini: đổi `CityArenaContract070.get(map).buildings` sang hàng của `Blocks.maps`.
4. Gỡ `trial()` khỏi `Host.server.luau` trước khi đóng gói phát hành.
5. Đo bộ nhớ và tốc độ khung hình trên máy yếu và điện thoại.

## Nhờ Gemini

- Từ lúc `attach` được gọi, `CityLife` không động vào nhà nữa. Adapter nhận từng sự kiện đúng một lần, `eventId` giống nhau trên mọi máy.
- `GrappleThrow` đi với `confirmed = false`: cú ném vừa bắt đầu chưa làm vỡ gì. Chỉ `WallImpact`, `FacadeBreach` và các va chạm đã xác nhận mới gây hỏng.
- `UrbanFlood080` và `WorldHeightQuery080` chưa được nối. Máy chủ vẫn coi nước là phẳng.

## Rủi ro

- **Quyền tài sản:** mẫu Pacific Rim chỉ để thử trên máy này, không có trong Git, quyền phát hành chưa xác minh. Đây là điểm chặn phát hành.
- **Studio:** phần lớn đợt này chưa được xem trong Studio, xem bảng ở `CLAUDE_070_TESTS.md`.
- **Hạn mức lưới:** phi công có mặt thật, khoang bên cạnh và Kaiju dùng chung hạn mức `EditableMesh`. Thiếu chỗ thì Kaiju về LOD2.
