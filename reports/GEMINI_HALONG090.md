# BÁO CÁO TÁI THIẾT VỊNH HẠ LONG 0.9.0 (`GEMINI_HALONG090`)

- **Modules:** `src/client/WorldHaLong.luau`, `src/client/HaLongHeroBayProps080.luau`, `src/client/HaLongWaterCalibration080.luau`, `src/client/HaLongLivingBay080.luau`, `art/world090/local_preview/HL_Chunk_A.w090bin`
- **Tài nguyên gốc 100% CC0 1.0:** `24` đảo đá vôi karst độc bản (`96 GLB` `LOD0/1/2/COL`, có rãnh khoét sóng triều `tidal notch`, hang biển `SungSotSeaCave`, vòm xuyên núi `LuonSeaArch`, Hòn Trống Mái `HonTrongMai`, khe nứt & tán cây mọc theo địa hình) + `5` bộ prop cong (`20 GLB`: thuyền gỗ Việt Nam cong, phao dẫn luồng có đối trọng & xích neo, trụ cảng bích thép + bu-lông + hà biển, làng chài nổi Cửa Vạn + lồng cá, xuồng nan) + `13` tài sản/PBR CC0 Poly Haven & ambientCG (`art/halong_realism_g1/ASSETS_LICENSES.json`).
- **Kiểm toán lỗi bản tích hợp (`TITAN_HALONG_INTEGRATED`):** Đã chỉ rõ `WorldHaLong.luau:430` vẽ 20 chóp voxel nhọn cũ đè lên 2 cụm 12 đảo mesh (`dòng 511`) và lỗi cộng đôi pivot trong `Bay.inc`.
- **P0 Super-Atlas:** `HL_Chunk_A` gộp đủ `13` asset anh hùng (`5` prop cong + `8` đảo karst độc bản) vào **1 `EditableMesh`** (`4,709` đỉnh, `8,788` tam giác, `90.4 KB`, `y = [-0.6 .. 89.0]`).
- **Bằng chứng hình ảnh (`[BLENDER RENDER]` — KHÔNG PHẢI ROBLOX PLAY):**
  - 12 góc chuẩn: [`art/world080_overhaul/renders/HaLong_12Shot_Polish080.png`](../art/world080_overhaul/renders/HaLong_12Shot_Polish080.png)
  - 3 góc Vai / Ngang Mặt Biển / Toàn Vịnh + clip 24f: [`art/halong_realism_g1/renders/G2_G4_HaLong_3Angles_Board.png`](../art/halong_realism_g1/renders/G2_G4_HaLong_3Angles_Board.png) · [`art/halong_realism_g1/renders/G4_HaLong_Water_Dynamics_BlenderPreview.mp4`](../art/halong_realism_g1/renders/G4_HaLong_Water_Dynamics_BlenderPreview.mp4)
  - Báo cáo chuyên sâu trước đó: [`reports/HALONG_WATER_GEMINI.md`](HALONG_WATER_GEMINI.md) · `[ROBLOX STUDIO PLAY]`: **`PENDING`**.
