# TITAN SYNC — WORLD050: KIẾN TRÚC PHÁ HỦY 5 TRẠNG THÁI & TƯƠNG TÁC ROBOT–THÀNH PHỐ

## 1. Hệ Thống Phá Hủy 5 Trạng Thái Pre-Fractured (`STATE 0` → `STATE 4`)

Được triển khai đồng nhất giữa **Blender 5.3 Pre-Fractured Meshes** (`art/world050_cities/exports/shanghai/ShanghaiTower_State0..4_*` & `newyork/NYC_Brick_State0/2/4_*`) và **Runtime Luau** (`DestructionConfig.luau` + `WorldDestructionSystem.luau`):

| State | Ngưỡng hư hại | Biến đổi hình học & vật liệu | Collision | Giao thông & Đèn |
|---|---:|---|---|---|
| **STATE 0 (`INTACT`)** | `0–17%` | Nguyên vẹn, kính phản chiếu, mái HVAC & biển LED sáng | `CanCollide = true` | Giao thông lưu thông bình thường |
| **STATE 1 (`DAMAGED`)** | `18–45%` | Nứt cục bộ vùng va chạm, vỡ kính, tắt 28% cửa sổ, mảnh rơi chân đế | `CanCollide = true` | Bụi bê tông & mảnh kính |
| **STATE 2 (`HEAVY_DAMAGE`)** | `46–73%` | Khoét thủng mảng mặt dựng **lộ khung cột thép H-beam & bản sàn bê tông nội thất**, khói bốc & cháy cục bộ có kiểm soát | `CanCollide = true` | Tắt 65% đèn |
| **STATE 3 (`PARTIAL_COLLAPSE`)** | `74–99%` | Nửa trên gãy nghiêng `20°` theo vector hướng va chạm, thép cong; nếu hỏng `Base`/`Corner` sẽ tự **sập trễ sau 1.2s** | Thu gọn chiều cao | Bụi dày sát mặt đường |
| **STATE 4 (`COLLAPSED`)** | `100%` | Sập hẳn thành đống đổ nát bê tông + dầm thép gãy nhô lên, tắt 100% đèn/biển hiệu | **Tắt hoàn toàn tường cũ (`CanCollide = false`, `ghostColliders = 0`)** để robot không bao giờ mắc kẹt | Tự động gọi `traffic:BlockRoadAt()` kích hoạt xe đổi làn vòng tránh |

---

## 2. Phân Biệt 5 Loại Vật Liệu & 6 Vùng Chịu Va Chạm

- **6 Vùng va chạm (`InferZone`):** `Base` (`×1.35`, dễ gây sập tiến triển), `Corner` (`×1.25`), `Glass` (`×1.20`), `Mid` (`×1.05`), `Upper` (`×0.85`), `Roof` (`×0.70`).
- **5 Họ vật liệu khác biệt rõ rệt:**
  - `GlassCurtain` (Thượng Hải / NYC hiện đại): vỡ kính sáng + tia lửa khung thép + lộ cột H-beam.
  - `BrickMasonry` (NYC gạch cổ điển): sụp mảng gạch đỏ-nâu + bụi nâu + lộ sàn gỗ/bê tông & cầu thang thoát hiểm.
  - `ReinforcedConcrete` / `SteelFrame`: chống chịu cao hơn (`1.25–1.45×`), lộ cốt thép cong.
  - `LimestoneKarst` (Vịnh Hạ Long): **`fireAllowed = false`** (tuyệt đối không cháy!), tạo đá vôi sạt lở + bụi đá xám + gọi `WaterDisplacement:TriggerSeaDropOrFall()` tạo sóng biển!

---

## 3. Tương Tác Robot/Kaiju Với Thành Phố & Xe Cộ

- **Bước chân (`OnMechFootstep`):** Vết nứt đường giới hạn pool (`max 8/14/22`), rung cột đèn trong bán kính `34 studs`, rung xe quanh `25 studs`, nghiền xe nằm trong `6 studs` (biến dạng móp bẹp + vỡ kính; chỉ **~8–20% xe** bốc cháy khi lực cực mạnh — kết quả đo stress test thực tế: `36 xe hỏng = 33 móp bẹp + 3 cháy`), tạo vòng sóng nước nếu `pos.Y <= waterY + 3.5`.
- **Quét đuôi (`OnKaijuTailSweep`):** Chuỗi va chạm có thứ tự dọc danh sách điểm quét → phá xe + gãy đổ cột đèn (`propsKnocked`) + hư hại mặt tiền tầng trệt.
- **Ngã rạp (`OnEntityFall`):** Nhận nhiều điểm tiếp xúc dọc thân kèm **per-frame debounce** chống kích hoạt nổ lặp nhiều lần trong cùng 1 frame.
- **Đồng bộ 2 Client & Rejoin (`ExportSnapshot` / `ApplySnapshot`):** Nén toàn bộ trạng thái phá hủy thành bảng `{ id, state, damage, leanDirX, leanDirZ }` gọn `< 1 KB`; tuyệt đối không truyền CFrame mảnh vỡ qua mạng!
