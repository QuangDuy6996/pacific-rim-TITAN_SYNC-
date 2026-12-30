# GEMINI_080_DESTRUCTION — Phá Hủy Thế Hệ 2 (`DestructionGen2_080.luau`)

- **Mã nguồn:** `src/client/DestructionGen2_080.luau` (mở rộng trên `WorldCombatAdapter070.luau`, `0` lỗi `luau-analyze`).
- **8 giai đoạn bền vững xuyên suốt trận đấu (`L80_10` PASS):**
  `Intact` → `SurfaceCracked` → `GlassBreached` → `FloorDamaged` → `FacadeDetached` → `Leaning` (nghiêng vật lý có điều kiện tới `18°` theo hướng lực + đếm ngược cảnh báo `1.4s` & âm thanh báo động!) → `Collapsing` (nghiêng tới `28°`) → `Rubble` (tắt collider, `0` ghost collider, đánh dấu cạnh đường bị chặn cho AI/NPC).
- **Bảo vệ nghiêm ngặt khi robot quăng Kaiju vào nhà:**
  - Chặn sự kiện chưa xác nhận từ server (`confirmed == false` → `unconfirmedRejected = 1`, nhà giữ nguyên `Intact`).
  - Chặn trùng `eventId` (`duplicatesRejected`).
  - Xác định đúng mặt va chạm (`North/South/East/West`), đúng tầng (`floorDamage[floorIdx]`), đúng hướng lực và vật liệu (`Glass/Brick/Concrete`).
  - **Không bao giờ sập cả tòa chỉ sau 1 cú ném:** Mỗi cú đánh giới hạn trần mất chịu lực tối đa `34%` — buộc phải tích lũy hư hại có điều kiện mới chuyển sang `Leaning → Rubble`.
- **Liên kết nội thất & Điều phối ngân sách hiệu ứng:**
  - Khi đạt `FloorDamaged`/`FacadeDetached`, tự gọi `InteriorUnderground080:onBuildingBreached(id, floor)` để hiện sàn/tường/nội thất bên trong, triệt tiêu hiện tượng "vỏ hộp rỗng".
  - Giới hạn `maxConcurrentCollapseFX` ngăn quá tải CPU/GPU khi nhiều tòa nhà đồng loạt hư hại.
  - Khôi phục sạch 100% qua `reset()` khi tái đấu.
- **Hình ảnh kiểm chứng `[BLENDER_RENDER]`:** Đủ chuỗi 5 bước (`13 PRE-DESTR` → `14 LOCAL DMG` → `15 PART COLL` → `16 FULL DESTR` → `17 AFTERMATH`) trên cả 6 bảng 20 góc (`Shanghai`, `NewYork`, `HaLong`, `Tokyo`, `HongKong`, `SanFrancisco`).
