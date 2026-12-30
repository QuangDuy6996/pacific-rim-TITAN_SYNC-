# GEMINI_DESTRUCTION070 — Phá Hủy Công Trình, Xe & Vật Thể Nhỏ

## 1. Kiến Trúc Phá Hủy Công Trình 8 Trạng Thái & 9 Vùng (`WorldCombatAdapter070.luau`)
- **8 trạng thái tiến triển có điều kiện:** `Intact` → `Cracked` → `Damaged` → `Breached` → `PartiallyCollapsed` → `Unstable` (cảnh báo rung/bụi `1.25s`) → `Collapsed` → `Rubble` (`colliderActive = false`, `0` ghost collider).
- **9 vùng cấu trúc mỗi tòa nhà:** `Facade`, `Glass`, `Corner`, `FloorGroup`, `Slab`, `SupportZone`, `Core`, `Roof`, `GroundFloor` kèm máu riêng từng tầng (`floorHealth[1..floors]`).
- **Bảo vệ chống lỗi thực chiến (`W70_06`, `W70_07`):**
  - Sự kiện ném chưa xác nhận va chạm (`confirmed == false`) bị chặn tuyệt đối (`reason = "awaiting_confirmed_impact"`), tòa nhà vẫn `Intact`.
  - Chặn trùng `eventId` (`duplicate_eventId`) và giới hạn tần suất ghì tường (`< 0.22s` → `contact_rate_limited`).
  - Quệt nhẹ (`BodyCollision` `Light`) chỉ tạo `Cracked` ở tầng bị chạm, giữ nguyên tầng trên (`floorHealth[top] = 100`) và **không bao giờ sập**.
  - Khi sập sang `Rubble`, tự đánh dấu cạnh đường bị chặn (`blockedEdges[edgeId] = true`), chuyển hướng giao thông và mở lối vòng cho AI qua `CityArenaContract070.findPath`.

## 2. Phá Hủy Phương Tiện 8 Trạng Thái (`W70_08`)
- **8 trạng thái:** `Intact` → `LightDent` → `ShatteredGlass` → `BodyDent` → `CrushedRoof` → `Flipped` → `Wrecked` → `Carcass`.
- Chân robot bước lên (`HeavyLanding`/`UrbanLanding`) nén giảm xóc (`suspensionCompress` tăng tới `1.0`), đá/hất tạo vận tốc & độ xoay theo đúng hướng lực.
- **Cháy chọn lọc & chặn chuỗi vô hạn:** Đòn động năng (`Kinetic`) **không tự bốc cháy**; chỉ năng lượng nhiệt/plasma/nổ (`Thermal`/`Plasma`/`Explosive`) đủ ngưỡng mới kích `LocalFire` + `BlackSmoke`. Va đập dây chuyền giới hạn cứng độ sâu `≤ 1` (`v2` chịu lực phụ, `v3` ngoài tầm = `0` sát thương).

## 3. Phá Hủy 5 Nhóm Vật Thể Nhỏ (`W70_09`)
| Loại vật thể | Phản ứng đã kiểm chứng (`tests/world070_master_suite.luau`) |
| :--- | :--- |
| `StreetLamp` | Nghiêng theo hướng lực → nhấp nháy (`FlickeringLamp`) → gãy/tắt điện + `ElectricSparks` (`st=3`) |
| `Tree` | Rung lá (`TreeLeaves`) → gãy nhánh → đổ theo hướng va chạm (`st=3`) |
| `Billboard` | Chớp sáng → mất điện → rơi khung/mảnh vỡ (`st=3`) |
| `FireHydrant` | Bật nắp + tia nước phun suy giảm theo thời gian + vũng nước loang (`puddle=6.54u`) |
| `Overpass` | Chỉ hư hại nặng với đòn cấu trúc `Colossal`, chuyển sang `st=3` & đánh dấu chặn nhánh đường |

## 4. Tính Nhất Quán Lite vs Cinema, Replay & Dual (`W70_12`, `W70_13`)
- **Lite === Cinema (`W70_12`):** Cùng chuỗi đòn trên `Lite` và `Cinema` cho **100% trạng thái công trình và cờ sập giống hệt nhau** (`verifyQualityParity = true`).
- **Replay & Dual (`W70_13`):** `replayFromLog` tái lập 100% snapshot ban đầu; `exportSnapshot`/`applySnapshot` đồng bộ 2 client khớp 100%; `reset()` hồi phục sạch cho tái đấu.
- **Hình ảnh kiểm chứng `[BLENDER RENDER]`:** So sánh `06 PRE-DESTRUCT` vs `07 POST-DESTRUCT` trong `Shanghai_12Shot_Board070.png` và `NewYork_12Shot_Board070.png`, cộng mô-đun phá vỡ đa lớp lộ cốt thép `W070_DamagedFacadeModule` (`LOD0–2 + COL`).
