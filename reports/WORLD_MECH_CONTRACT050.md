# HỢP ĐỒNG TƯƠNG TÁC MÔI TRƯỜNG ↔ MECH & KAIJU (`WORLD_MECH_CONTRACT050.md`)

**Phiên bản:** 1.0 (Alpha 0.5.0 → 0.6.0)
**Bên nhận & trình diễn môi trường:** Gemini (`src/client/WorldDestructionSystem.luau`, `TrafficController.luau`, `EnvironmentalFX.luau`, `WaterDisplacement.luau`, `FireSmokeController.luau`)
**Bên phát sự kiện chuyển động & chiến đấu:** Claude (`Rig.luau`, `HeroRig.luau`, `Battle.luau`, `Boss.luau`) & Codex (tích hợp server authority cho trạng thái phá hủy công trình quan trọng)

---

## 1. Nguyên Tắc Ranh Giới & Mạng

1. Gemini **không chỉnh sửa trực tiếp** Rig, Animation, AI quái vật, Combat damage hay Camera của Claude.
2. **Server Authority cho phá hủy công trình quan trọng:** Server chỉ đồng bộ bản nén `WorldSnapshot` (mảng `{ id, state: 0..4, damage: 0..100, leanDirX, leanDirZ }`, `< 1 KB` cho toàn thành phố). **Tuyệt đối không gửi CFrame từng mảnh vỡ hay từng phương tiện trang trí qua RemoteEvent.**
3. Mọi hàm dưới đây đều có **chống kích hoạt trùng trong cùng 1 frame (`per-frame debounce`)** và **0 cấp phát `Instance.new`** trong runtime.

---

## 2. Danh Mục 7 Sự Kiện Cần Nhận Từ Claude / Codex

| # | Tên hàm trên `WorldDestructionSystem` | Nguồn phát | Tham số & Đơn vị | Tần suất tối đa | Phản ứng môi trường | Phương án dự phòng (Fallback) |
|---|---|---|---|---|---|---|
| 1 | `OnMechFootstep(pos, isWet, mass)` | Event chạm đất từ Foot IK / Gait | `pos: Vector3` (studs), `isWet: boolean`, `mass: number` (0.8–1.6) | 2–4 Hz / robot | Vết nứt đường giới hạn pool, rung đèn đường & xe quanh 25u, bẹp xe trong 6u, sóng nước nếu `pos.Y <= waterY + 3.5` | Nếu thiếu event chân, lấy vị trí `root` mỗi 0.5s khi tốc độ > 2 stud/s |
| 2 | `OnShoulderScrape(pos, vel, mass)` | Va chạm ngang thân/vai khi di chuyển sát nhà | `pos: Vector3`, `vel: Vector3` (stud/s), `mass: number` | ≤ 10 Hz | Vỡ kính cục bộ, chuyển `STATE 0→1`, mảnh kính & bụi rơi | Bỏ qua an toàn nếu không phát |
| 3 | `OnKnockbackIntoBuilding(pos, vel, mass)` | Khi robot hoặc quái bị đánh văng vào công trình | `pos: Vector3`, `vel: Vector3` (stud/s), `mass: number` | Theo đòn đánh mạnh | Tính hư hại theo động năng & 6 vùng (`Base/Mid/Upper/Roof/Glass/Corner`), sập trễ 1.2s nếu hỏng chân đế | Server gửi trực tiếp `ApplySnapshot` |
| 4 | `OnPunchThrough(pos, dir, strength)` | Đòn đấm / đập mạnh trúng công trình | `pos: Vector3`, `dir: Vector3` (unit), `strength: number` (0.5–2.5) | Theo đòn đánh | Khoét thủng mặt dựng (`STATE 2`), lộ khung thép & mặt sàn, văng mảnh theo hướng đấm | Giữ công trình nguyên vẹn nếu không phát |
| 5 | `OnKaijuTailSweep(points, dir, radius, strength)` | Quái vật/Boss quét đuôi qua phố | `points: { Vector3 }` (3–6 điểm dọc cung quét), `dir: Vector3`, `radius: number` (8–16u), `strength: number` | 1 lần / đòn quét | Phá chuỗi xe cộ (móp/bẹp, ~20% bốc cháy), đổ cột đèn đường, hư hại tầng trệt công trình theo thứ tự cung quét | Nhận 1 điểm tâm `{ center }` vẫn chạy đúng |
| 6 | `OnEntityFall(contactPoints, mass)` | Robot hoặc Boss ngã rạp xuống phố / biển | `contactPoints: { Vector3 }` (chân, hông, ngực, vai), `mass: number` | 1 lần / cú ngã | Debounce 1 frame tránh nổ lặp; tạo chuỗi bụi/vỡ công trình dọc thân hoặc cột nước & sóng lớn nếu rơi xuống biển | Nhận `{ rootPos }` đơn vẫn tạo sóng/bụi chuẩn |
| 7 | `ApplySnapshot(snap)` / `ExportSnapshot()` | Server → Client khi đồng bộ 2 máy hoặc người chơi **Rejoin giữa trận** | `snap: { mapId, blackout, evacuating, buildings: [{ id, state, damage, leanDirX, leanDirZ }] }` | Khi có tòa đổi State hoặc khi Rejoin | Đặt tức thì toàn bộ công trình về đúng `STATE 0..4` + tắt collision tường đã sập + chặn làn giao thông bị đổ nát | Nếu chưa có snapshot, mọi tòa mặc định `STATE 0` |

---

## 3. Ví Dụ Tích Hợp Gọn Cho Codex

```luau
local WorldDestructionSystem = require(client.WorldDestructionSystem)
local worldSys = WorldDestructionSystem.new(workspace, "Shanghai", -2.2, "Balanced")
worldSys:RegisterCityBlock("SH_Hero_W1", "GlassCurtain", Vector3.new(-34, 34, 26), Vector3.new(22, 68, 20))
-- Khi nhận bước chân hoặc va chạm từ Claude/Server:
worldSys:OnMechFootstep(footWorldPos, true, 1.15)
worldSys:OnKnockbackIntoBuilding(hitPos, knockbackVel, 1.35)
-- Khi có người chơi mới Rejoin sau khi thành phố đã bị phá:
local snap = worldSys:ExportSnapshot() -- từ Server / Host
lateClientSys:ApplySnapshot(snap)      -- 100% khớp trạng thái phá hủy & collision!
```
