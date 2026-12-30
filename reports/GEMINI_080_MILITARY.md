# GEMINI_080_MILITARY — Lực Lượng Quân Đội & Cứu Hộ Hỗ Trợ Môi Trường

- **Mã nguồn:** `src/client/MilitarySupport080.luau` (`0` lỗi `luau-analyze`).
- **Tài sản Blender 5.3:** `art/world080/MilitarySupport080_Pack.blend` + **40 GLB** (`10` đơn vị × `LOD0/LOD1/LOD2/COL 12 tris`, `allValidationPass = true` trong `art/world080/asset_audit_080.json`).
- **Ảnh kiểm định `[BLENDER_RENDER]`:** `renders/world080/MilitarySupport080_Showcase.png` + 10 thumbnail tại `renders/world080/thumbs/M080_*.png`.

## 1. Danh Sách 10 Đơn Vị Hỗ Trợ (Tách Biệt Hoàn Toàn Với Trực Thăng Vận Chuyển Robot Của Claude)
1. `M080_ArmoredVehicle` (Xe thiết giáp 6×6) — `1,016` tris LOD0 / `12` tris COL
2. `M080_CommandVehicle` (Xe chỉ huy có radar) — `1,228` tris LOD0 / `12` tris COL
3. `M080_TransportTruck` (Xe vận chuyển sơ tán) — `900` tris LOD0 / `12` tris COL
4. `M080_RescueVehicle` (Xe cứu hộ / cứu hỏa có thang) — `848` tris LOD0 / `12` tris COL
5. `M080_ReconHelicopter` (Trực thăng trinh sát nhỏ có đèn pha mũi) — `960` tris LOD0 / `12` tris COL
6. `M080_RescueHelicopter` (Trực thăng cứu nạn bờ biển trắng-cam) — `936` tris LOD0 / `12` tris COL
7. `M080_SupportAircraft` (Máy bay trinh sát phản lực giả tưởng) — `724` tris LOD0 / `12` tris COL
8. `M080_PatrolBoat` (Tàu tuần tra ven bờ) — `564` tris LOD0 / `12` tris COL
9. `M080_ObserverDrone` (Drone quan sát 4 cánh quạt kín) — `808` tris LOD0 / `12` tris COL
10. `M080_MobileCommandPost` (Trạm chỉ huy dã chiến có ăng-ten & tháp đèn) — `676` tris LOD0 / `12` tris COL

## 2. Hành Vi & Hợp Đồng Không Can Thiệp Sát Thương (`L80_05` PASS)
- Tuần tra vòng ngoài (`X = ±96`), quỹ đạo trên không & luồng biển; bật đèn tìm kiếm quét đêm/mất điện (`searchlightsOn = 10`), **tự động rút lui khỏi vùng nhà sập** (`notifyCollapseOrDanger` → `retreatsTriggered = 3`), Drone tự chuyển `WEATHER_HOLD` khi bão ≥ `0.85`.
- Cung cấp adapter chỉ hiển thị `onServerSupportVisualEvent(cue)` nếu server Claude gửi tín hiệu hỗ trợ — **tuyệt đối không tự quyết định sát thương gameplay**.
