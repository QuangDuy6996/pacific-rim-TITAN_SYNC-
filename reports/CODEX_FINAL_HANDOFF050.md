# Bàn giao cho Codex (Alpha 0.5.0)

Nhánh `qa/claude-integration050`, thư mục `TITAN_INTEGRATION050`. Chưa hợp nhất vào `master`, chưa đẩy lên mạng, chưa phát hành.

## Không đổi

RemoteEvent `Command` và `Frame`, thứ tự tham số, epoch, số thứ tự lệnh, Reactor, hai ghế, kinh tế, DataStore, phần thưởng, thời gian Survival. Mọi trường cũ của gói `Frame` còn nguyên.

## Trường mới trong gói `Frame` (thêm, không thay)

| Trường | Khi nào có | Ý nghĩa |
|---|---|---|
| `s.mechs[i].dmg` | Trong trận | Chuỗi ngắn: mức hư của 24 bộ phận, chỉ để vẽ |
| `bay.rev`, `bay.at`, `bay.back`, `bay.long` | Ở sảnh sau trận | Số hiệu ca sửa, giây đã sửa (−1 là chưa bắt đầu), 5 giây máy về khoang, tổng thời gian sửa |
| `bay.snap` | Hai gói đầu và khi client xin lại | `BattleDamageSnapshot`, `Schema` có số phiên bản, không chứa Instance |
| `prep.id`, `prep.kind`, `prep.at`, `prep.long`, `prep.wait` | Đã sẵn sàng, chưa vào trận | Phim đang chạy: `Full`, `Short` hoặc `Rematch`; giây hiện tại; tổng; người này đã xong và đang chờ |
| `prep.map`, `prep.mission`, `prep.robot`, `prep.x` | như trên | Bản đồ, nhiệm vụ, robot thật và vị trí xuất phát máy chủ sẽ dùng |
| `prep.partner`, `prep.mate`, `prep.of`, `prep.done` | như trên | Tên bạn lái; `Sync`, `Done` hoặc `Lost`; số người và số người đã xong |

`C.map[nhiệm vụ]` trong `Config.luau` là nơi duy nhất nói nhiệm vụ nào dùng bản đồ nào ở phía máy chủ.

## Lệnh mới qua `Command`

| Lệnh | Giá trị | Máy chủ làm gì |
|---|---|---|
| `Join` | `v` = 0 vào ngay; 1 lướt, 2 ngắn, 3 đầy đủ | Chọn phim cho riêng người gửi. Client cũ gửi 0 nên vào ngay như trước |
| `Prep` | 1 | Bỏ qua phim. Trận bắt đầu khi mọi người xong, tối đa 46 giây |
| `Bay` | 1 | Hoàn tất sửa ngay. Giá trị khác: xin lại `bay.snap` |

Bỏ qua không cho lợi thế: mọi người vào trận cùng lúc, tại cùng vị trí máy chủ đặt.

## Dữ liệu hư hại

- `BattleDamage.luau` ghi sổ từ hàm `B.struck` trong `Battle.luau`, sau khi sát thương đã được tính. Sổ không trả gì về chiến đấu.
- Ảnh chụp được tạo trước khi trận bị xóa. Mỗi `MatchId` chỉ tạo một lần nên không ghi trùng.
- Client không gửi dữ liệu hư hại nào.
- Lịch sử sửa giữ trong phiên (`u.repairs`, tối đa 8), không ghi vào hồ sơ. Muốn lưu lâu dài thì Codex quyết định cấu trúc.
- Sửa chữa miễn phí và tự động. Không thêm phí, Robux hay lợi thế.

## Phần QA cần biết trước khi phát hành

Các công cụ sau chỉ chạy khi `RunService:IsStudio()` và có `workspace.WorldQA`: phím F1–F6, lệnh thử `Order` trong `Host.server.luau` (`trial`). Server thật không có `WorldQA` nên không ai gọi được, nhưng nên xóa khi đóng gói bản phát hành.

## Model robot và quái

- Model nằm ở `assets_local/` và `build/TitanSync_Play050.rbxlx`, đều bị Git bỏ qua. Bản `build/TitanSync.rbxlx` không chứa model và tự dùng thân khối.
- Bản Play dựng lưới bằng `EditableMesh` tại máy người chơi. Đây là cách thử cục bộ, không dùng để phát hành: hạn mức bộ nhớ chỉ đủ một máy chi tiết, một quái và các máy khác ở mức thấp.
- Khi được phép tải lên: thay `MechBody.build` bằng MeshPart có cùng tên xương. Các mô-đun chuyển động không phải sửa.
- Quyền phát hành của gói model tải về **chưa được xác minh**. Tên và hình dáng Gipsy Danger, Striker Eureka, Leatherback, Otachi thuộc phim Pacific Rim; cần có phép hoặc thay thiết kế trước khi công bố.

## Việc nên để Codex quyết định

1. Có đưa nhánh này vào nhánh chung hay không.
2. HUD trong trận đang che phần dưới robot ở màn hình nhỏ.
3. Nhà cửa chưa có va chạm phía máy chủ: robot đi xuyên được vào nền nhà, client chỉ làm nhà hỏng.
4. Trùm Leviathan dùng thân Otachi phóng 1,38 lần và tối màu, vì gói model chỉ có hai quái.
