# TITAN SYNC — SHATTERDOCK 07 HANGAR V3.0: BÁO CÁO TIẾN ĐỘ (M00–M40)

- **Worktree:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050`
- **Nhánh Git:** `feature/world050` (nối tiếp nền tảng Environment Rebuild V2 `a5c4930` và mốc đầu V3 `c902c38`)
- **Mục tiêu:** **TITAN SYNC — INDUSTRIAL HANGAR & MAINTENANCE V3.0 (SHATTERDOCK 07)** — Visual Reference Driven Development, chất lượng mục tiêu ≥ 75/100, tương thích 100% hợp đồng Claude (`MAINTENANCE_CONTRACT050.md` & `DEPLOYMENT_CONTRACT050.md`).
- **Trạng thái kiểm chứng:** Tất cả kiểm thử mã nguồn chạy trong **Lune Headless / Luau CLI / Python Build / Blender 5.3** (`[SIMULATION / OFFLINE]`). **CHƯA chạy Roblox Studio Live Playtest / Studio Profiler** (2 phiên `RobloxStudioBeta` của người dùng/AI khác đang mở; không can thiệp và không tải lên Roblox Cloud).

---

## 1. Bảng Tiến Độ Theo Cột Mốc (M00–M40)

| Mốc | Hạng mục | Sản phẩm đầu ra thực tế | Trạng thái |
|---|---|---|---|
| **M00–M03** | Trích xuất 4 video nguồn (A/B/C/D) giữ đúng tỷ lệ khung hình, lọc mờ/trùng + 6 bảng tham chiếu | `art/hangar_v3/references/video_A..D/` (169 frame + 4 contact sheet), `REF_01_Hangar.png` .. `REF_06_Deployment.png` | **HOÀN THÀNH** (`c902c38`) |
| **M04–M05** | Nghiên cứu 10 nhóm công trình ngoài đời (NASA VAB, Boeing Everett, Hyundai H-Dock, KUKA/ABB/FANUC, Double-Girder Crane, OSHA Grating...) + đối chiếu hợp đồng Claude `H = 27.0 studs` | `reports/HANGAR_V3_REFERENCES.md` | **HOÀN THÀNH** (`c902c38`) |
| **M11** | Bộ 12 vật liệu PBR công nghiệp (`M01`–`M12`) + bảng kiểm chứng 3 ánh sáng | 50 ảnh texture `512×512` tại `art/hangar_v3/textures/m01..m12_*.png` + `art/hangar_v3/materials/MaterialLibrary_V3_3Lights.png` | **HOÀN THÀNH** (`c902c38`) |
| **M06–M16** | Dựng cảnh chính **Shatterdock 07** (12 khu A–L, nhập read-only TS01 `H=27u`, 6 tầng sàn lưới & cầu thang zic-zac, 4 tay hàn 6-DOF, 7 lớp tia lửa hàn rơi, 2 cầu trục dầm đôi, 16 kỹ sư PPE, hố khô bảo trì, phòng điều khiển, cổng 32w×34h) + **HERO SHOT 01** | `art/hangar_v3/blender/Shatterdock07_V3.blend`, `HeroShot01_ReferenceBoard.png`, `HeroShot01_Blockout.png`, `HeroShot01_Material.png`, `HeroShot01_BlenderFinal.png`, `HeroShot01_2x2_Showcase.png` | **HOÀN THÀNH** (Đã mở xem thị giác từng ảnh, Pass 2 đạt **86/100** Cycles AgX) |
| **M17–M26** | Kết xuất đủ **10 cảnh bắt buộc** (`SCENE 01` → `SCENE 10`) kiểm tra góc nhìn & ánh sáng | `art/hangar_v3/scenes/SCENE_01_MaintenanceOverview.png` .. `SCENE_10_EmergencyRepair.png` (đã sửa lại góc thông thoáng `SCENE_06` & `SCENE_08` sau kiểm tra thị giác) | **HOÀN THÀNH** |
| **M27–M31** | Xuất **Modular Kit V3** (6 bộ asset có `LOD0.glb`, `LOD0.fbx`, `LOD1.glb` [-55%..-58%], `COL.glb` [12 tris] + kiểm tra Round-Trip 100%) + video hoạt ảnh tay hàn cố định góc máy | `art/hangar_v3/blender/HangarV3_ModularKit.blend`, `art/hangar_v3/exports/*`, `hangar_v3_kit_roundtrip.json`, `art/hangar_v3/videos/WeldingCycle_V3.mp4` (`48 frames @ 24fps`, H.264 Cycles) | **HOÀN THÀNH** |
| **M32–M37** | Triển khai đủ **10 module Luau Hangar V3 độc lập** (khớp 100% hợp đồng `MAINTENANCE_CONTRACT050.md` & `DEPLOYMENT_CONTRACT050.md`) + stress test toàn diện | `src/client/{IndustrialLighting,WeldingFX,IndustrialArm,RepairCrane,ServicePlatform,PowerConnector,HangarDoor,MaintenanceWorkers,HangarEnvironment,MaintenanceBridge}.luau` + `tests/hangar_v3.luau` (**11/11 PASS**, `runtimeAlloc=0`, `leaked=0`) | **HOÀN THÀNH** (`[SIMULATION]`) |
| **M38–M39** | Đóng gói Place QA độc lập `build/QA_Hangar_V3.rbxlx` (`258 Parts`, `10 modules`, `333 KB`) + ảnh so sánh trung thực `[BLENDER RENDER V3]` vs `[ROBLOX NATIVE FALLBACK V3]` | `build/QA_Hangar_V3.rbxlx`, `HeroShot01_RobloxFallback.png`, `HeroShot01_Blender_vs_Roblox.png` | **HOÀN THÀNH** (Chờ Codex mở trong Roblox Studio) |
| **M40** | Kiểm thử hồi quy toàn dự án + 6 báo cáo bắt buộc + commit sạch trên `feature/world050` | `reports/HANGAR_V3_{PROGRESS,REFERENCES,QUALITY,PERFORMANCE,CODEX_HANDOFF,NEXT_SESSION}.md` | **HOÀN THÀNH** |

---

## 2. Xác Nhận Bảo Toàn & Ranh Giới AI

- **Tuyệt đối không chỉnh sửa** bất kỳ tệp nào thuộc Claude hoặc Codex (`Battle.luau`, `Rig.luau`, `HeroRig.luau`, `AnimMath.luau`, `Effects.luau`, `Cinematic.luau`, `Record.luau`, `Trade.luau`, `Journal.luau`, `Play.client.luau`, `Port.luau`, `Hud.luau`, `src/server/*`, `tools/build.py`, hay các worktree `TITAN_MECH050`, `TITAN_CODEX`, `TITAN_CLAUDE`).
- Toàn bộ 10 module mới đứng hoàn toàn độc lập trong `src/client/`, sẵn sàng để Codex nối trực tiếp vào `MechMaintenance.luau` và `Deployment.luau` của Claude qua hợp đồng `HangarEnvironment.new()` và `MaintenanceBridge.NewDeploymentEnvironment()`.
- Không `git push`, không tự merge vào `master`, không tải asset lên Roblox Cloud, không commit `build/TitanSync.rbxlx` hay `reports/tests.txt`.
