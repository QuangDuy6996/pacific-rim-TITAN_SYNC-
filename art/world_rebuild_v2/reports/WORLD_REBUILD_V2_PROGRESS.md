# TITAN SYNC — WORLD REBUILD V2: NHẬT KÝ TIẾN ĐỘ (M00–M50)
**Mục tiêu khẩn cấp:** Nâng chất lượng thị giác 3 bản đồ cốt lõi từ mức đánh giá cũ (**Thượng Hải 5/10, New York 3/10, Vịnh Hạ Long 3/10**) lên **≥ 7/10** bằng quy trình nghiên cứu ảnh thật → dựng hình Blender PBR → kiểm định trực quan từng góc ảnh → xuất gói game-ready LOD0/LOD1/COL → nâng cấp bản Roblox QA V2.  
**Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050` | **Nhánh:** `feature/world050`

---

## Bảng Tổng hợp các Mốc Hoàn thành (M00–M50)

| Mốc | Hạng mục | Sản phẩm chính | Trạng thái | Ghi chú kiểm định |
|---|---|---|---|---|
| **M00–M01** | Khóa cấu trúc thư mục V2 & kiểm định 6 ảnh gốc `World050_4ee7339` | `art/world_rebuild_v2/*` | HOÀN THÀNH | Giữ nguyên vẹn 100% ảnh đối chứng gốc |
| **M02–M04** | Nghiên cứu 90 góc ảnh thực tế ngoài đời (30 góc × 3 địa danh) | `REF_Shanghai.md`, `REF_NewYork.md`, `REF_HaLong.md` | HOÀN THÀNH | Đủ 6 nhóm × 5 góc cho từng địa danh |
| **M05** | Thư viện 38 Texture PBR `512×512` (tự sinh bằng NumPy + Blender 5.3) | `textures/v2_*.png` + `tools/v2_build_pbr_textures.py` | HOÀN THÀNH | Đã tự kiểm ảnh & tinh chỉnh 2 vòng (bỏ đốm gỉ loang trên thép & làm mềm vết nứt đá vôi) |
| **M06–M20** | **Thượng Hải Rebuild V2** (Lục Gia Chủy 4 đại tháp + 28 cao ốc + The Bund + cảng 2 cần cẩu + tàu hàng + đường nhựa ướt + mây bão & sương đêm) | `Shanghai_Rebuild_V2.blend`, 6 ảnh Cycles, `Shanghai_Before_After.png`, 4 hero GLB/FBX | HOÀN THÀNH | Tự kiểm 2 vòng: sửa lỗi gán vật liệu bevel trên sàn bê tông, xoay UV đường nhựa E-W, hạ kè Pudong mở phản chiếu sông Hoàng Phố, kéo cần cẩu lên ray bến, chỉnh lại cam 4! |
| **M21–M31** | **Vịnh Hạ Long Rebuild V2** (32 đảo karst điêu khắc hữu cơ có chân khoét sóng + rừng nhiệt đới phủ đỉnh + Hòn Trống Mái tách mỏ + làng chài Cửa Vạn + 5 thuyền buồm gỗ + sóng Leviathan + sương bình minh) | `HaLong_Rebuild_V2.blend`, 6 ảnh Cycles, `HaLong_Before_After.png`, 3 hero GLB/FBX | HOÀN THÀNH | Tự kiểm 2 vòng: đổi toàn bộ đỉnh nón nhọn sang dạng vòm karst Hạ Long thật, phủ rừng tán dày lên 35% đỉnh núi, tách khe hở ánh sáng giữa 2 mỏ Hòn Trống Mái, đóng kín mũi thuyền gỗ, thay hộp sóng vuông bằng vệt bọt & vây Leviathan hữu cơ, đổi góc cam 4 tránh trụ bến! |
| **M32–M41** | **New York Rebuild V2** (One WTC 8 tam giác vát chuẩn toán học + Cầu Brooklyn vòm nhọn Gothic & 4 cáp parabol + 34 tòa nhà Lower Manhattan 5 phong cách + cầu thang thoát hiểm + tháp nước gỗ + Subway + nhựa đường ướt + 4 loại xe) | `NewYork_Rebuild_V2.blend`, 6 ảnh Cycles, `NewYork_Before_After.png`, 4 hero GLB/FBX | HOÀN THÀNH | Tự kiểm & sửa ngay góc cam 4 (Cầu Brooklyn) từ trong nhà ra mặt sông East River để lộ trọn 2 tháp đá Gothic & 4 dây cáp treo cong parabol! |
| **M42** | Hợp nhất Thư viện Asset V2 + tự sinh LOD1 (-58% tris) & Collision Proxy (12 tris) | `Environment_Asset_Library_V2.blend` + `asset_library_v2_manifest.json` | HOÀN THÀNH | 11/11 asset đạt chuẩn ≤ 10,000 tris của Roblox |
| **M43–M44** | Nâng cấp Roblox Native V2 (`WorldKit`, `WorldShanghai`, `WorldHaLong`, `WorldNewYork`) & đóng gói 4 Place QA V2 | `QA_Shanghai_V2.rbxlx`, `QA_HaLong_V2.rbxlx`, `QA_NewYork_V2.rbxlx`, `TitanSync_WorldLab_V2.rbxlx` | HOÀN THÀNH | 100% PASS `tools/build.py`, `world050.luau`, `world_matrix050.luau` (2,160 tổ hợp, 0 lỗi) |
| **M45–M50** | Ảnh so sánh `*_Blender_Roblox.png`, 3 video walkthrough `*_Gameplay_V2.mp4` & bộ 6 báo cáo nghiệm thu V2 | `videos/*_Gameplay_V2.mp4`, `before_after/*_Blender_Roblox.png`, `reports/WORLD_REBUILD_V2_*.md` | ĐANG HOÀN TẤT | Hoàn tất kiểm tra video & commit cuối |

---

## Các Lỗi Thị Giác Đã Tự Phát Hiện & Sửa Ngay Trong Quá Trình Render (Self-Critique Log)

1. **Thượng Hải V2 (Pass 1 → Pass 2):**
   - *Lỗi phát hiện:* Hàm `add_box` sau lệnh `bevel` ghi đè `material_index` khiến sàn bê tông Dock 07 dính texture thép gỉ cam; đường nhựa Đông–Tây có vạch đôi vàng chạy dọc; tường kè Pudong cao che phản chiếu nước; chân cần cẩu Đông thò ra ngoài mép bến; cam 4 nằm trong trụ cửa Hangar.
   - *Đã sửa:* Khắc phục dứt điểm `add_box`, làm sạch texture `v2_industrial_steel`, tách mesh đường nhựa xoay UV 90°, hạ bờ kè Pudong + trồng cây ven sông, kéo cần cẩu vào ray `X=±138`, thêm mây đêm + Mist Pass và dời cam 4 ra bãi mở.
2. **Vịnh Hạ Long V2 (Pass 1 → Pass 2):**
   - *Lỗi phát hiện:* Đỉnh núi karst bị bóp thành hình nón nhọn kiểu mũ phù thủy; tán cây dẹt bám lác đác như nấm bên vách; hai mỏ Hòn Trống Mái dính thành 1 vòm; sóng Leviathan như 2 thanh gỗ trắng; mũi thuyền gỗ bị hở; trụ bến che nửa phải ảnh làng chài nổi.
   - *Đã sửa:* Tái tạo dáng đỉnh vòm karst Hạ Long thật, phủ thảm tán cây rậm rạp trên 35% đỉnh đảo, tách rõ khe trời giữa mỏ Trống–Mái, đóng kín mũi/đuôi thuyền, điêu khắc lại vệt bọt sóng hữu cơ + vây lưng Leviathan, dời góc cam 4 lấy trọn làng chài Cửa Vạn.
3. **New York V2 (Pass 1 → Fix Cam 4):**
   - *Lỗi phát hiện:* Cam 4 chụp Cầu Brooklyn bị đặt bên trong một tòa nhà Manhattan ở `X=124`.
   - *Đã sửa:* Dời cam 4 ra khoảng trống trên mặt sông East River `(204, 46, -10)` hướng thẳng 2 tháp Gothic & 4 dây cáp parabol.
4. **Roblox CSV Preview Plates:**
   - *Lỗi phát hiện:* Ma trận camera CSV gốc trỏ trục `-Z` xuống sàn khi chuyển sang Blender.
   - *Đã sửa:* Dùng chuẩn `to_track_quat("-Z", "Y")` khớp 100% góc nhìn Blender V2 để ghép đối chứng trung thực trên 3 tấm `*_Blender_Roblox.png`.
