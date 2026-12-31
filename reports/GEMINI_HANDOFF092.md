# BÁO CÁO BÀN GIAO ALPHA 0.9.2 — XÁC MINH HIỂN THỊ KHI CHƠI (`GEMINI_HANDOFF092`)

- **Worktree độc lập:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090`
- **Nhánh Git:** `feature/gemini-world090` (tiếp nối trực tiếp từ `70b7b99`; KHÔNG `git push`, KHÔNG upload/publish, KHÔNG sửa Claude/`MechBody`/`MechActor`/`master`/build dùng chung, KHÔNG đóng `RobloxStudioBeta PID 34084` của Claude).
- **Chuỗi Commit Alpha 0.9.2:**
  - **M1–M2 (`c6ec426`):** Chế độ hiển thị thật (`AUTO_BEST | PREVIEW_VISIBLE | PREVIEW_HIDDEN | FALLBACK_ONLY`) lưu bền khi đổi map + hiển thị rõ `visibleSource` + tách dứt khoát `Switch30x` khỏi `RealMeshAccept` + manifest bắt buộc độc lập (`World092RequiredManifest.luau`) + xác minh PBR qua `ContentProvider:PreloadAsync` + log `failedAssetIds` / `loadDurationMs` / `actualPartsLoaded`.
  - **M3 (`f56859d`):** Bộ điều tiết bộ nhớ dùng chung ưu tiên actor (`World092BudgetGovernor.luau`) + hook `onActorMeshBudgetPressure()` cho Codex (KHÔNG sửa `MechBody.luau`) + giải phóng chunk cũ & thử lại có giới hạn (`maxRetries <= 3`).
  - **M4 (`016bc0f`):** Bộ đo hành lang tự động (`World092CorridorProbe.luau`), sửa lỗi che khuất `ShoulderLocked` từ 80% → **0%**, bản QA tự chạy `tools/export_world092_autoqa.luau` và bộ kiểm thử mới `tests/world092_display_manifest_budget_suite.luau` (**7/7 PASS**).
  - **M5 (commit chốt 0.9.2):** Kiểm toán quyền sử dụng 15 ZIP NY/SH (`reports/GEMINI_LICENSE_AUDIT092.md`, **15/15 `HOLD`**), xuất `build/TitanSync_World092_AutoQA.rbxlx` (`buildHash=016bc0f`), cập nhật `build/TitanSync_World091_QA.rbxlx` và bàn giao này.
- **Checkpoint chung:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\AI_SHARED\checkpoints\GEMINI092.md`

---

## 1. Chi Tiết Hoàn Thiện Đủ 5 Mục Của Codex (`AI_SHARED/GEMINI_WORLD092.md`)

### Mục 1 (P0) — Chế độ hiển thị thật & Tách kết quả đổi map 30 lần khỏi nghiệm thu mesh thật
- **Đã thay nút `Real/FB` giả (chỉ đổi `Transparency`) bằng bộ chuyển chế độ thật** (`mgr:setDisplayMode(mode)`):
  - `AUTO_BEST` / `PREVIEW_VISIBLE`: hiển thị lớp Cloud hoặc Preview hiện có.
  - `PREVIEW_HIDDEN`: ẩn `liveParts`, **giữ nguyên trạng thái ẩn sau khi đổi map**, báo rõ `visibleSource = "PREVIEW_HIDDEN"` (người chơi đang nhìn fallback bên dưới).
  - `FALLBACK_ONLY`: **giải phóng thật** toàn bộ `EditableMesh` & `liveParts` (`envSlotsHeld = 0`), **giữ bền khi đổi map**, báo `visibleSource = "FALLBACK_ONLY"`.
- **Tách riêng 2 kết luận (`pipeline:evaluateAcceptance()`):**
  - `7 preview + 0 cloud` chạy qua **30 lần đổi NY ↔ SH** cho kết quả: `switchRunnable = true` (`Switch30x = PASS`) nhưng **`realMeshAccepted = false`** (`RealMeshAccept = FAIL`, lý do `INSUFFICIENT_REAL_CLOUD_MESH:0/7_cloud_7/7_preview`).

### Mục 2 (P0) — Manifest độc lập, Phân biệt Gán ID vs Tải thành công & Xác minh PBR
- **Manifest độc lập:** [`src/shared/World092RequiredManifest.luau`](../src/shared/World092RequiredManifest.luau) (tách khỏi dữ liệu đầu vào của caller, quy định đủ district bắt buộc và từng mảnh split LOD0 bắt buộc — ví dụ `ny_empire_state` bắt buộc đủ 4 phần `_01aa/_01ab/_01ba/_01bb`).
- **Đã kiểm thử toàn bộ lỗi biên trong `W092_T02` & `W092_T03`:**
  - Mất hẳn `ny_empire_state` khỏi đầu vào → `FAILED` (`MISSING_REQUIRED_DISTRICT_FROM_INPUT`, `counts.error = 1`).
  - Trùng district (`ny_blvd` lặp) hoặc trùng Cloud `partId` → `FAILED` (`DUPLICATE_DISTRICT_INPUT` / `DUPLICATE_PART_ID`, ghi vào `failedAssetIds`, không cộng đúp).
  - Thiếu 1 phần trong cụm đa mảnh (`ny_empire_state` chỉ có 3/4 phần, thiếu `_01bb`) → `FAILED` (`INCOMPLETE_DISTRICT_PARTS:3/4_missing=ny_empire_state_LOD0_01bb`, ghi `actualPartsLoaded = 30 / expectedPartsTotal = 31`).
  - Phân biệt `assignedAssetIds` vs `loadedAssetIds`; **từ chối `FullPBR`** khi thiếu `ContentProvider:PreloadAsync` (`PBR_UNVERIFIED_NO_CONTENT_PROVIDER`) hoặc khi texture trả `AssetFetchStatus.Failure` (ghi đúng URI texture lỗi, `kind = "texture"`, `loadDurationMs`).
  - Hủy giữa lúc `PreloadAsync` → hủy sạch `MeshPart` + `SurfaceAppearance` tạm (`0` rò rỉ, `cancelled = true`).

### Mục 3 (P0) — Chia sẻ ngân sách Mesh+Image ưu tiên Robot/Kaiju (KHÔNG sửa `MechBody`)
- **Module mới:** [`src/client/World092BudgetGovernor.luau`](../src/client/World092BudgetGovernor.luau) nối trực tiếp vào `World090StreamingManager`.
- **Cách Codex gọi khi `MechActor` / `MechBody` báo `"budget"` (không cần sửa `MechBody.luau`):**
  ```lua
  -- Gọi khi actor/Kaiju gặp lỗi mesh_budget hoặc picture_budget:
  local res = streamingMgr:onActorMeshBudgetPressure({
      actorId = "Leatherback",     -- tên robot/Kaiju cần ưu tiên
      reason = "mesh_budget",      -- "mesh_budget" | "picture_budget" | "memory_pressure"
      requestedSlots = 2,          -- số slot/đơn vị ngân sách actor cần giải phóng
      forceFallback = false,       -- true nếu muốn ép về Tier 1 ngay
  })
  -- Môi trường tự hạ cấp trước (Tier 3 -> Tier 2 -> Tier 1/0), gọi pipeline:unloadAll() đồng bộ
  -- giải phóng chunk cũ và trả về { degraded, prevTier, newTier, freedSlots, envSlotsHeld, retryRecommended }.
  -- Khi nạp lại môi trường dưới tải hẹp, dùng thử lại có giới hạn (<= 3 lần):
  streamingMgr:loadMap(mapId, preset, profile, { useBoundedRetry = true, maxRetries = 2 })
  -- Kiểm tra tài nguyên môi trường đang giữ:
  local held = streamingMgr:getHeldResources()
  ```
- **Kết quả mô phỏng bể chung 6 đơn vị (`W092_T04` & `W092_T05`):**
  - Môi trường giữ 2/6 + Hero Mech 2/6 → Kaiju cần 3/6 gặp `mesh_budget` → gọi `onActorMeshBudgetPressure` hạ môi trường `T3 -> T1`, giải phóng 2 slot → **Kaiju nạp mesh thật thành công (5/6)**; môi trường thử lại có giới hạn (`2` lượt), `0` rò rỉ.
  - **30 lượt đổi đủ 4 map** kèm tải actor đồng thời & 6 xung áp lực ngân sách → `peakPool = 6/6`, sau kết thúc `finalEnvSlots = 0`, `finalParts = 0`, `leaked = 0`.

### Mục 4 (P1) — Bản QA Tự Chạy Times Square + Bến Thượng Hải & Hướng Dẫn Chạy 1 Lần
- **Build QA tự chạy:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090\build\TitanSync_World092_AutoQA.rbxlx` (`1,810,186` bytes, `buildHash=016bc0f`, XML `<roblox version="4">`).
- **Trạng thái Studio Play:** **`PENDING (NO ROBLOX STUDIO MCP)`** — phiên này không có Studio MCP và máy đang mở `RobloxStudioBeta PID 34084` của Claude (`TITAN_CLAUDE090`, giữ nguyên không đóng). **KHÔNG lấy Blender hay CLI thay cho Studio Play.**
- **Phát hiện đã tự sửa trước khi bàn giao:** `World092CorridorProbe` phát hiện `ShoulderLocked` ở NewYork ban đầu bị `Titan27u_Proxy` che **80%** tia nhìn trung tâm → đã dời camera lệch vai phải (`X = -4`) đưa độ che khuất về **0%** trên cả NY và SH (`NewYork: float=0, road=72u, occ=0%` · `Shanghai: float=0, road=72u, occ=0%`, `[CLI_SIMULATION]`).
- **Cách Codex chạy 1 lần lấy số liệu Play thật:**
  1. Mở `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090\build\TitanSync_World092_AutoQA.rbxlx` trong một cửa sổ Roblox Studio riêng (không đóng phiên của Claude).
  2. Bấm **Play (F5)** và chờ **~9 giây** (không cần bấm nút): script `World092_AutoQA_TimesSquare_Shanghai` tự chạy tuyến **Times Square (Sidewalk 2.1u → Shoulder Locked)** rồi tự chuyển sang **Bến Thượng Hải (Sidewalk 2.1u → Shoulder Locked)** và in trọn bộ 2 dòng đo giữa `WORLD092_AUTOQA_REPORT_START ... WORLD092_AUTOQA_REPORT_END` ra Output (gồm `FootGap`, `Float`, `RoadClear`, `EmptySlices`, `ShoulderOcc%`, `p50/p95 ms`, `MemBefore -> MemAfter (Delta)`, số mesh từng loại `CloudPBR/CloudNoPBR/Prev/FB/CLI/Err`, và `Vis`).
  3. Sau giây thứ 9, có thể bấm thử `Mode: AUTO` (đổi chế độ hiển thị thật), `NY<->SH x30` và `Actor Budget` trực tiếp trên HUD.

### Mục 5 — Đối Chiếu Quyền Sử Dụng 15 Gói NY/SH
- **Hồ sơ đầy đủ:** [`reports/GEMINI_LICENSE_AUDIT092.md`](GEMINI_LICENSE_AUDIT092.md) & [`art/world092/NY_SH_15ZIP_LICENSE_AUDIT.json`](../art/world092/NY_SH_15ZIP_LICENSE_AUDIT.json).
- **Kết quả:** **15/15 GIỮ `HOLD`** (`0/15` có file license trong ZIP; tìm thấy metadata Sketchfab Standard của tác giả `abhayexe` trong `ny_city_base`, dấu vết `.blend` Sketchfab ở 3 gói NY, và tệp IP `lego-batman` trong ZIP gốc `ny_empire_state` → `HOLD_THIRD_PARTY_IP_DETECTED`). Toàn bộ 15 gói đều đã có phương án thay thế bằng tài sản nguyên bản Blender 5.3 + PBR CC0 1.0.

---

## 2. Kết Quả & Lệnh Chạy Lại Toàn Bộ Kiểm Thử (`[SIMULATION / CLI]`)

```powershell
cd "C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090"
$env:PATH = "C:\Users\QUANG DUY\Documents\TITAN_SYNC\kit;" + $env:PATH
lune run tests/world091_pipeline_tdd.luau
lune run tests/world091_cloud_129glb_suite.luau
lune run tests/world091_corridor_qa_suite.luau
lune run tests/world092_display_manifest_budget_suite.luau
lune run tests/world090_living_earth_suite.luau
& "C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe" -X utf8 tools/build.py
```

| Bộ kiểm thử | Kết quả |
|---|---|
| `tests/world091_pipeline_tdd.luau` (091) | **10/10 PASS** |
| `tests/world091_cloud_129glb_suite.luau` (091) | **3/3 PASS** |
| `tests/world091_corridor_qa_suite.luau` (091) | **5/5 PASS** (tổng 091: **18/18 PASS**) |
| `tests/world092_display_manifest_budget_suite.luau` (092 mới) | **7/7 PASS** |
| `tests/world090_living_earth_suite.luau` (090) | **7/7 PASS** |
| `tools/build.py` | **EXIT 0** (`139` nguồn nhúng, `perf_leak` PASS, `0` runtime `Instance.new`) |

---

## 3. Lỗi / Hạn Chế Còn Mở
1. **`ROBLOX_STUDIO_PLAY_PENDING`:** Thiếu Studio MCP trong phiên & `PID 34084` thuộc Claude → chưa có log Output Play thật, ảnh chụp Play thật và MicroProfiler `p95`/RAM thật từ `build/TitanSync_World092_AutoQA.rbxlx`.
2. **`CLOUD_UPLOAD_BLOCKED` (`RealMeshAccept = FAIL`, `FullPBR = NO`):** Chưa có Experience ID & phê duyệt upload → hiện chỉ có `Local EditableMesh Preview` (`0` Cloud MeshPart thật, `0` SurfaceAppearance PBR xác minh).
3. **`LICENSE_HOLD_15_NY_SH`:** Toàn bộ 15 gói ZIP NY/SH giữ nguyên trạng thái `HOLD` cho tới khi chủ dự án cấp chứng từ bản quyền hoặc duyệt thay thế hoàn toàn bằng bộ model nguyên bản Blender 5.3 + PBR CC0.
