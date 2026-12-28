**Mở file này trước để xem kết quả đầy đủ nhất:** `build/TitanSync_WorldLab050.rbxlx` (World Lab tích hợp 3 thành phố chính nâng cấp, thành phố sống, phá hủy, thời tiết & chuyển bản đồ nóng `F1..F4`).

---

# TITAN SYNC — WORLD050 → ALPHA 0.6.0 | BỘ SẢN PHẨM MÔI TRƯỜNG ĐẦY ĐỦ

**Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050` · **Nhánh:** `feature/world050`

## 1. Đủ 6 Place QA mở trực tiếp trong Roblox Studio (100% hiển thị offline bằng native Parts)

| # | Place QA `.rbxlx` | Nội dung & Cách xem nhanh |
| :-: | :--- | :--- |
| 01 | `build/TitanSync_WorldLab050.rbxlx` | **World Lab tổng hợp (Khuyên mở trước):** Thượng Hải nâng cấp + CitySim + cờ `WorldLab_Enabled`. Bấm Play → Enter, dùng **`F1`** Thượng Hải, **`F2`** New York, **`F3`** Vịnh Hạ Long, **`F4`** đổi sáng/thời tiết/giai đoạn từng map, **`L`** Lite/Cinema |
| 02 | `build/QA_Shanghai.rbxlx` | **Thượng Hải — Iron Waterfront:** Hangar Dock 07, The Bund (Hải Quan & mái vòm cổ điển), tàu container, cầu vượt, 4 siêu tháp Lục Gia Chủy, 3 ánh sáng (`night_rain`, `sunset`, `overcast_day`) |
| 03 | `build/QA_NewYork.rbxlx` | **New York — Last Evacuation:** One WTC trọn đỉnh, Cầu Brooklyn đúng bờ Đông, giao lộ hở sườn, Subway, taxi/buýt/cứu thương/cứu hỏa, 3 trạng thái thành phố |
| 04 | `build/QA_HaLong.rbxlx` | **Vịnh Hạ Long — Abyssal Awakening:** 20 biến thể đảo karst (vòm hang xuyên thủy, rãnh đá, vách dựng), Hòn Trống Mái, Làng nổi, thuyền buồm, 3 tầng độ sâu nước, dấu sóng Leviathan |
| 05 | `build/QA_Hangar.rbxlx` | **Hangar 3D & 10 Khu vực Căn cứ Ngoài Trận (M01–M10, N01–N10):** bệ khóa chân thủy lực, cổng 2 lớp, cánh tay bảo dưỡng, Command Center, Phòng chiến thuật, Phòng Kaiju, Khu trưng bày... |
| 06 | `build/QA_Destruction.rbxlx` | **Sandbox Phá hủy 6 bậc (F01–F10):** cụm Bến Thượng Hải & container đang sụp đổ + mảnh vỡ bê tông & khói bụi từ `DebrisPool` |

## 2. Đủ 5 File Blender Nguồn, 150 Module Kiến Trúc, 10 Texture PBR & Gói GLB/FBX
- `art/world050/World050_ModularKit.blend` (**150 biến thể E01–E10** kèm UV, PBR, pivot, collision, LOD)
- `art/world050/Shanghai_Architecture.blend`, `NewYork_Architecture.blend`, `HaLong_Environment.blend`, `Hangar_Industrial.blend`
- Thư viện 10 Texture PBR `.png`: `art/world050/textures/`
- Gói xuất cục bộ `.glb`/`.fbx` & kiểm toán vòng tròn xuất–nhập: `art/world050/export/` (`architecture_library_manifest.json`, `module_audit.json`, `E01..E10.glb`, `Mod_Dock07_HangarFrame.{glb,fbx}`)

## 3. Ảnh Render & 4 Video Demo (Blender 5.3 từ hình học Roblox thật)
- **Video Walkthrough Thượng Hải:** `art/world050/walkthrough_shanghai.mp4`
- **Video Phá hủy Thành phố:** `art/world050/demo_destruction.mp4`
- **Video Chuyển Thời tiết & Thời gian:** `art/world050/demo_weather_time.mp4`
- **Video Tổng hợp Môi trường Toàn Dự án:** `art/world050/world050_showcase.mp4`
- **Ảnh toàn cảnh, Hangar, Hoàng hôn, Bão, Trước/Sau phá hủy (T01–T07):** `art/world050/showcase/`
- **3 cặp ảnh Trước/Sau Thượng Hải & góc sau vai 3 map:** `art/world050/before/`, `art/world050/after/`, `art/world050/newyork/`, `art/world050/halong/`
- **10 ảnh Prototype Chiến trường Mở rộng (D01–D10, gồm TP.HCM Landmark 81 & Đà Nẵng Cầu Rồng):** `art/world050/prototypes/`

## 4. Báo Cáo Bàn Giao & Checkpoint
- Bàn giao Claude (hợp đồng `WorldBridge` 13 API & 27 Marker): `reports/WORLD_MECH_INTEGRATION.md`, `reports/WORLD050_CLAUDE_MARKERS.md`
- Bàn giao Codex & Kiểm thử Ma trận 2,160 tổ hợp & Hiệu năng: `reports/WORLD050_CODEX_HANDOFF.md`, `reports/WORLD050_TEST_MATRIX.md`, `reports/WORLD050_PERFORMANCE.md`
- Chuyên đề kỹ thuật: `reports/WORLD050_DESTRUCTION.md`, `WORLD050_OCEAN.md`, `WORLD050_WEATHER.md`, `WORLD050_CITY_SIMULATION.md`, `WORLD050_HANGAR.md`, `WORLD050_ASSET_AUDIT.md`
- Checklist tổng A01–T10 & tiếp nối phiên: `reports/GEMINI_WORLD_MASTER_PROGRESS.md`, `reports/NEXT_SESSION_WORLD050.md`
