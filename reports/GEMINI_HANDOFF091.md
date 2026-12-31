# BÁO CÁO BÀN GIAO ALPHA 0.9.1 — NGHIỆM THU HÌNH ẢNH THẬT (`GEMINI_HANDOFF091`)

- **Worktree độc lập:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090`
- **Nhánh Git:** `feature/gemini-world090` (nối trực tiếp từ `107c7a4`; KHÔNG `git push`, KHÔNG publish, KHÔNG tự upload Cloud, KHÔNG sửa Claude, `master` hay bản build dùng chung; KHÔNG đụng `RobloxStudioBeta PID 34084` của Claude).
- **Chuỗi Commit Alpha 0.9.1:**
  - **M1 (`d26e175`):** Sửa `CityMeshPipeline090` theo TDD (test đỏ `0/7` → xanh `10/10`): tách trạng thái `runnable / hasFullMesh / hasFullPreview / hasFullPbr`, cấm CLI & fallback tính là mesh thật, mỗi district đúng 1 trạng thái + lý do + ID, chống race đổi map khi chờ async, hủy sạch `EditableMesh`/`MeshPart` tạm khi lỗi/hủy, sửa nhánh Cloud áp transform + PBR.
  - **M2 (`66a6c03`):** Đối chiếu đủ **129/129** GLB tách (`TITAN_CITY_LOCAL080/upload/` vs `manifest.json`, `0` sai lệch) + **148/148** GLB CC0 (`32` HK + `20` đạo cụ Hạ Long + `96` 24 đảo karst Hạ Long), giữ riêng tại `World091FullDetailCatalog.luau` không thay bằng 5 chunk preview, bổ sung dry-run offline & mock transform test (`3/3 PASS`).
  - **M3–M5 (commit chốt 0.9.1):** HUD QA + Camera tập trung mốc (`ny_empire_state`, `ny_blvd`, `sh_crosswalk_signals`, `Kowloon`, `HaLong Foot`) + góc ngang vỉa hè `2.1u` + góc sau vai khóa tọa độ; 4 tuyến chơi Hero Corridor chi tiết cao; nướng lại màu UV thật cho 5 chunk preview + đồng bộ bố cục không chồng lấn; bảng kiểm định hình học Trước/Sau; xuất `build/TitanSync_World091_QA.rbxlx`.
- **Checkpoint chung:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\AI_SHARED\checkpoints\GEMINI091.md`

---

## 1. Phân Tách Minh Bạch 3 Môi Trường Kiểm Định (Không Đánh Tráo Kết Quả)

| Hạng mục | Nhãn trạng thái | Kết quả xác minh thực tế |
|---|---|---|
| **Mô phỏng CLI / Luau Unit & Stress** | `[SIMULATION / CLI]` | **PASS 70/70** trên toàn bộ suite 0.9.1 + hồi quy 0.7.0–0.9.0 + `tools/build.py` **EXIT 0** (`136` nguồn, `perf_leak` PASS, `0` runtime `Instance.new`, `0` rò rỉ). **KHÔNG đại diện cho FPS Roblox Studio thật.** |
| **Ảnh kiểm định bố cục / chân nhà Blender** | `[BLENDER RENDER — GEOMETRY AUDIT]` | Đã render & soi trực tiếp 2 vòng Trước (`W091_BEFORE_4Corridors_AuditBoard.png`) và Sau (`W091_AFTER_4Corridors_AuditBoard.png`) ở đúng tọa độ `Sidewalk 2.1u` & `Shoulder Locked`. **KHÔNG thay thế ảnh Roblox Studio Play.** |
| **Bản Demo QA độc lập (Studio Play)** | `[QA_DEMO — ROBLOX STUDIO PLAY: PENDING]` | Đã đóng gói `build/TitanSync_World091_QA.rbxlx` (`1,768,120` bytes, XML `<roblox version="4">`). **CHƯA CHẠY PLAY THẬT** vì phiên này không có Roblox Studio MCP và máy đang mở `RobloxStudioBeta PID 34084` của Claude (`TITAN_CLAUDE090`). |
| **Gameplay tích hợp Claude + World** | `[INTEGRATED_GAMEPLAY: PENDING]` | Claude (`TITAN_CLAUDE090` `3f21133da2fc`) đã nối `CombatWorld.luau` vào `WorldCombatContract090`. Chờ Codex gộp nhánh & nghiệm thu Play tích hợp. |
| **Upload Asset Cloud (`rbxassetid://`)** | `[CLOUD_UPLOAD: BLOCKED / DRY-RUN ONLY]` | Toàn bộ `129` GLB tách NY/SH + `148` GLB CC0 HL/HK giữ nguyên `robloxAssetId = nil`, đã qua dry-run offline (`maxGroundError = 0.0000`). Chờ Experience ID & chủ dự án phê duyệt. |

---

## 2. Kết Quả Kiểm Thử Tự Động (`[SIMULATION / CLI]`)

| Bộ kiểm thử | Kết quả | Chi tiết bằng chứng |
|---|---|---|
| `tests/world091_pipeline_tdd.luau` | **10/10 PASS** | Trước khi sửa trên `107c7a4`: **0/7 (RED)**. Sau sửa: CLI không tính vào realMesh/preview; fallback/preview tách khỏi realMesh/PBR; thiếu chunk, hex/buffer/NaN/tri-index hỏng, OOM mesh budget, Cloud lỗi, AssetService lỗi/ném ngoại lệ, đổi map giữa lúc chờ async (cả EditableMesh lẫn Cloud MeshPart) đều hủy sạch mesh tạm (`0` rò rỉ, `0` tràn sang map mới); áp đủ `Size/CFrame/Yaw/PivotOffset/GroundSkirt/SurfaceAppearance`; 30× đổi NY(7) ↔ SH(6) đạt sạch. |
| `tests/world091_cloud_129glb_suite.luau` | **3/3 PASS** | Khớp **129/129** GLB tách + **148/148** GLB CC0 (`0` sai lệch, `0` >20MB, `0` >20k tris/prim, `0` ID giả); dry-run offline 4 map (`LOD0`: NY=31, SH=9, HK=8, HL=29, `maxGroundError=0.0000`); gắn thử 40/40 phần LOD0 NY/SH qua mock `AssetService` đạt chuẩn transform, bottom-pivot, yaw, neo đáy & PBR (`0` rò rỉ). |
| `tests/world091_corridor_qa_suite.luau` | **5/5 PASS** | 5 camera tập trung mốc + 4× Sidewalk `2.1u` + 4× Shoulder Locked + HUD snapshot; 30× đổi NY(7 quận, 2 slot) ↔ SH(6 quận, 1 slot) qua `World090StreamingManager` (`0` lỗi, `≤2` slot, `0` rò rỉ); 4/4 tuyến Hero Corridor đạt `auditGeometry()` (`0` nhà bay, `0` chồng lấn AABB, `0` đoạn đường trống, `0` lặp texture); 4/4 tuyến thử đủ 5 tín hiệu `WorldCombatContract090` (tầng 8, cột đèn, xe nhẹ/nặng, sóng bước chân, rơi nước) với `leaked = 0 (48,860/48,860)`; kiểm tra XML v4 `build/TitanSync_World091_QA.rbxlx`. |
| `tests/world090_living_earth_suite.luau` | **7/7 PASS** | Đã bỏ giả lập CLI sai lệch ở `W090_T01`; `30×` đổi 4 map, `100` va chạm (`0` alloc), `leaked = 0 (28,950/28,950)`; `[CLI_SIMULATION]` `LITE p95=0.923ms`, `BAL p95=0.954ms`, `CIN p95=1.044ms`. |
| Hồi quy `hongkong080` + `halong_realism` + `livingworld080` + `world070` | **45/45 PASS** | `6/6` HK + `6/6` HL + `18/18` LW080 (`leaked=0`) + `15/15` W070 (`leaked=0`). |
| `tools/build.py` | **EXIT 0** | `136` nguồn nhúng, `edit view 1511 parts`, `perf_leak` 10 vòng Lite/Cinema PASS (`0` runtime `Instance.new`). |

---

## 3. Bằng Chứng Hình Ảnh & Các Lỗi Phát Hiện / Đã Sửa Sau Soi Trực Tiếp
*(Ghi chú trung thực: toàn bộ ảnh dưới đây là **`[BLENDER RENDER — GEOMETRY AUDIT]`** dùng chính các mesh GLB thật + hình học Hero Corridor 0.9.1 ở đúng góc máy `World091QaCameraRig.luau`; **KHÔNG** phải ảnh chụp Roblox Studio Play.)*

- **Ảnh Vòng 1 (Trước khi sửa):** `art/world091/renders/W091_BEFORE_4Corridors_AuditBoard.png`
  - **4 lỗi thật phát hiện khi soi mắt thường:**
    1. `ny_buildings` (`yaw=90`, dài `479u`) cắt ngang lòng đường Times Square; `ny_times_square` (`z=-235`) và `sh_apartments` (`z=-160`) tràn đè lên vạch sang đường và chắn kín mặt sông Hoàng Phố.
    2. `Titan27u_Proxy` đứng sát camera `ShoulderLocked` và chắn ngang tầm nhìn `Sidewalk 2.1u`.
    3. Khối đá trụ trong `HeroCorridor091` (Hạ Long) che mất đảo karst CC0 điêu khắc thật (`HL_Karst_01`).
    4. Cột đèn `sh_fire_signals` / `sh_crosswalk_signals` bị trừ nhầm `p02 = +5.14u` làm lún chân cột.
- **Ảnh Vòng 2 (Sau khi sửa):** `art/world091/renders/W091_AFTER_4Corridors_AuditBoard.png`
  - **Times Square (NY):** Lòng đường & vạch sang đường 100% thông thoáng, taxi vàng + cột đèn + trụ chân tòa nhà áp sát mặt đường (`0` bay), bảng LED đa kích thước, đường chân trời `ny_times_square` / `ny_empire_state` dựng phía sau biên Bắc.
  - **Bến Thượng Hải (SH):** Tường chắn lũ + lan can đá/sắt mở thoáng ra **sông Hoàng Phố rộng mở**, nhìn thẳng sang cụm Lục Gia Chủy thật (`sh_sandboxie`, thấy rõ tháp Đông Phương Minh Châu), cột `sh_crosswalk_signals` đặt đúng vạch sang đường (`ground_pct = 0.0`).
  - **Kowloon / Central (HK):** Lối nhìn thông suốt, `HK_FacetTower_Landmark` + `HK_GlassFootbridge_38u` + xe buýt 2 tầng + taxi đỏ/bạc CC0 đặt sạch không xuyên nhau.
  - **Chân đảo Hạ Long (HL):** Đảo đá vôi CC0 điêu khắc thật (`HL_Karst_01..08`) + thuyền gỗ cong CC0 hiện rõ sau cầu phao Cửa Vạn có phao xanh và cọc neo, không còn khối hộp che chắn.

---

## 4. Hướng Dẫn Codex / Chủ Dự Án Chạy Nghiệm Thu Roblox Studio Play (`PENDING`)
1. **Đường dẫn build QA độc lập:**
   `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090\build\TitanSync_World091_QA.rbxlx`
   *(Không đóng phiên `RobloxStudioBeta PID 34084` của Claude — mở một cửa sổ Roblox Studio riêng cho tệp này.)*
2. **Thao tác tái hiện sau khi bấm Play (`F5`):**
   - Kiểm tra bảng **World091 QA Menu** góc trên trái: đọc `Map`, `BuildHash`, `VERDICTS (Runnable / FullMesh / FullPreview / FullPBR)`, `ASSETS (RealMesh / Preview / Fallback / Errors)`, `PERF (p50/p95 ms, MemBefore/MemAfter/Delta)` và danh sách từng district (`1` trạng thái + lý do + ID).
   - Bấm lần lượt **`Focus:EmpireSt`**, **`Focus:NY Blvd`**, **`Focus:SH Cross`**, **`Focus:Kowloon`**, **`Focus:HL Foot`** để xác nhận từng mốc có mặt đúng vị trí.
   - Bấm **`Sidewalk 2.1u`** kiểm tra chân công trình sát mặt đường/vỉa hè (`0` nhà bay), sau đó bấm **`Shoulder Lock`** và bấm **`Real/FB`** để chụp ảnh Trước/Sau tại đúng 1 tọa độ cố định.
   - Bấm **`NY<->SH x30`** để xác minh đủ **7 quận NY** và **6 quận SH** qua 30 lần đổi liên tiếp và đọc `dMem (MB)` + `p95 (ms)` thật.
   - Bấm **`Hit Floor 8`**, **`Hit Lamp`**, **`Car Light`**, **`Car Heavy`**, **`Step Wave`**, **`Water Drop`** để kiểm tra phản hồi môi trường qua `WorldCombatContract090`.
   - Mở MicroProfiler (`Ctrl+F6`) đo `p95` thực tế trên 3 profile `LITE / BALANCED / CINEMA` và chụp ảnh Play thật cho đủ 4 bản đồ.

---

## 5. Lỗi / Hạn Chế Còn Mở (Trung Thực, Không Tự Chấm Đạt)
1. **`ROBLOX_STUDIO_PLAY_PENDING`:** Thiếu Roblox Studio MCP trong phiên và `PID 34084` đang thuộc Claude → chưa có ảnh chụp Play Mode thật, chưa có số đo `p95` MicroProfiler & RAM Studio thật trên 4 map.
2. **`CLOUD_UPLOAD_BLOCKED` (`FullMesh = NO`, `FullPBR = NO`):** Vì chưa có Experience ID & phê duyệt upload nên bản QA hiện chỉ chạy `Local EditableMesh Preview` (`COLOR_0`, chưa có `SurfaceAppearance` PBR). Riêng cụm photogrammetry lớn (`ny_times_square` 391k tris nén còn 3.8k tris) và dây mảnh trên `sh_crosswalk_signals` vẫn thô ở bản preview cho tới khi upload bộ **129 GLB tách đầy đủ chi tiết** (`World091FullDetailCatalog.luau`, trong đó `sh_crosswalk_signals_LOD0_01.glb` chỉ 10,992 tris nguyên khối sắc nét).
3. **Bản quyền 15 ZIP NY/SH:** Vẫn ở trạng thái `UNKNOWN_INTERNAL_QA_ONLY`; riêng **148 GLB gốc CC0** (Hong Kong + Hạ Long) và **18 bộ PBR CC0 1.0** đã sạch bản quyền để upload ngay khi chủ dự án duyệt.
