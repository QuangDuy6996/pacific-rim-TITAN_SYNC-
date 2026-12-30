# GEMINI_WORLD070 — Tổng Quan Thế Giới Sống Alpha 0.7.0

- **Worktree / Nhánh:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_HALONG_OCEAN` (`feature/gemini-halong-ocean`)
- **Nền kế thừa:** `3ab00d0` → `cdc3600` (PILOT_LIFT_CITY) → `86fcd4a` (M1) → `57bfa3e` (M2) → `71be467` (M3) → `1eb7f31` (M4) → `c8af534` (M5)
- **Chính sách an toàn:** **0 `git push`**, **0 xuất bản/upload**, **0 chỉnh sửa file lõi Claude/Codex**, giữ nguyên `RobloxStudioBeta` PID `32660`.

## 1. Triết Lý Map Chiến Đấu Trong Phố & Bảng Đối Chiếu 3 Bản Đồ

| Bản đồ | Tên thư mục `World_*` | Dạng chiến trường | Số công trình chiến đấu | Điểm đáp thông trời (`R≥28u`) | Bảng 12 góc `[BLENDER RENDER]` |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **Thượng Hải** | `World_Shanghai_Dock07` | Đại lộ `76u` + 2 đường vòng `38u` + cầu vượt `38u` + cầu đi bộ kính + công trường cần trục tháp + Bến sông Hoàng Phố | 8 khối cao ốc + Dock 07 + Bến Thượng Hải | 3 (`SH_Drop_MainAve`, `SH_Drop_MidCross`, `SH_Drop_BundPlaza`) | `renders/world070_master/Shanghai_12Shot_Board070.png` |
| **New York** | `World_NewYork_Manhattan` | Đại lộ so le `76u` + 2 đường vòng `38u` + Công viên `NY_PocketPark_West` + giàn giáo Local Law 11 + biển Midtown + nhà gạch 3 tầng chiều cao | 11 khối Manhattan + cầu Brooklyn + Midtown | 3 (`NY_Drop_MainAve`, `NY_Drop_EastAlley`, `NY_Drop_NorthCross`) | `renders/world070_master/NewYork_12Shot_Board070.png` |
| **Vịnh Hạ Long** | `World_HaLong_Bay` | Vịnh karst đá vôi 12 đảo + luồng nước sâu theo chiều cao robot `27u` (`11% / 32.5% / 49.4% / 84%`) + làng chài Cửa Vạn + du thuyền | 0 tòa nhà (giữ nguyên vịnh) | 1 (`HL_Drop_MainBay`, mặt nước thoáng `R=42u`) | `renders/world070_master/HaLong_12Shot_Board070.png` |

## 2. Tư Liệu Tham Chiếu Thực Tế (PHẦN 2)
- `references/world070/REF_Shanghai_070.md` — 10 góc nghiên cứu Thượng Hải (Lujiazui, Pudong, Diên An, The Bund, mưa đêm, cảng container).
- `references/world070/REF_NewYork_070.md` — 10 góc nghiên cứu New York (Manhattan canyon, tháp nước mái, Subway, Local Law 11, hơi nước).
- `references/world070/REF_HaLong_070.md` — 10 góc nghiên cứu Vịnh Hạ Long (địa chất karst, rãnh triều, làng chài nổi, du thuyền, sương hoàng hôn).

## 3. Công Cụ Dựng & Kiểm Định Độc Lập (`WorldTools070.luau`)
- Sinh phố theo hạt giống (`generateCityBySeed`): kiểm định 5 seed × 2 thành phố, `0` chồng lấn AABB, bảo toàn đại lộ `76u` và 2 đường vòng `38u`.
- Tự kiểm định: `checkBuildingOverlaps` (`0` overlap cả 3 map), `auditBossNavigation` (`intact` & `detour` sau sập cho Boss `34u`), `auditSpawnsAndDrops`, `checkCameraOcclusionRisk`, `computeDensityAndDestructionMap` (lưới 4×4 = 16 ô), `verifyQualityParity` (`Lite === Cinema` 100%).
- Place QA hợp nhất Studio: `build/TitanSync_World070_MasterQA.rbxlx` (`394,903 bytes`, 22 module, XML `<roblox version="4">`, 3 map + 10 thời tiết + bãi thử 6 vật liệu + HUD kiểm tra trạng thái công trình & FPS).
