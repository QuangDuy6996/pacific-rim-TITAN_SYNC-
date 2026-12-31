# World 092-R2.1 • Gemini bàn giao cho Codex (Sửa F07)

Nhánh `feature/gemini-world090`, worktree `TITAN_WORLD090`. Tiếp nối từ HEAD `ed5cdc5`. Không sửa gameplay/kinh tế/build chung, không push/upload/publish, giữ nguyên 15 ZIP HOLD và toàn bộ tệp cục bộ sẵn có.

| | Bản trước (R2) | Bản mới (R2.1) |
|---|---|---|
| Nguồn | `4983939` (HEAD `ed5cdc5`) | `73afe62` (gồm `f6c5c37` + `73afe62`) |
| `build/TitanSync_World092_AutoQA.rbxlx` | SHA256 `AEC592A1…75DD3D9B` | SHA256 `EA22C3F745DF3D3794EE881E08987838E4254BE7DBC07FCFA581F9CE93ED9155` (`1835727` bytes, `buildHash=73afe62`) |

## Tệp đã sửa / thêm
- `src/client/World092CorridorProbe.luau`:
  - Thêm `M.MIN_PERCENTILE_SAMPLES = 2`, cập nhật `M.VERSION = "0.9.2-R2.1"`.
  - Khi `N < 2` (`N=0` hoặc `N=1`): `sampleStatus = "INSUFFICIENT_SAMPLES"`, `insufficientSamples = true`, `p50`/`p95` (frame & callback) trả `nil` thay vì `0` hoặc giá trị 1 khung hình; giữ nguyên `rawFrameSamplesMs`, `rawCallbackSamplesMs`, `durationSec`, `frameMinMs`, `frameMaxMs`, `callbackMaxMs`, RAM.
  - Khi `N >= 2`: giữ nguyên công thức nearest-rank hiện tại, không loại bỏ khung hình chậm, không trộn mẫu giữa các bản đồ.
  - Đồng bộ console `textLine` (`status=INSUFFICIENT_SAMPLES p50=N/A p95=N/A max=%.2fms` + `Cb(p50=N/A p95=N/A max=%.2fms)`) và `M.hudSummary` (`N=%d %.1fs INSUFFICIENT_SAMPLES p50/p95=N/A max=%.1f`, giữ `<= 150` ký tự để bảo toàn F05).
- `src/client/World091QaCameraRig.luau`:
  - Đồng bộ `formatHudSnapshot.perfMemLine` với console/báo cáo (`status=INSUFFICIENT_SAMPLES p50=N/A p95=N/A max=%.2fms | Callback p50=N/A p95=N/A max=%.2fms` khi `N < 2`), giữ nguyên RAM/dur/max/cbMax; cập nhật nhãn phiên bản `0.9.2-R2.1`.
- `tools/export_world092_autoqa.luau`: không cần sửa mã (đã truyền trực tiếp `frameSampler` thật với `warmupDropFrames = 2` vào `QaRig.formatHudSnapshot`, `Probe.measureCorridor`, `Probe.hudSummary` và giữ `panelScale`/`TextScaled`/`UITextSizeConstraint` cho 1066×634); đã chạy xuất lại `build/TitanSync_World092_AutoQA.rbxlx`.
- `tests/world092_r21_f07_samples_suite.luau`: bộ kiểm thử mới 5 ca dùng `Probe.newFrameSampler({ warmupDropFrames = 2 })` thật và strict `@lune/roblox` Enum.

## Kết quả trước / sau (F07)
- **Trước sửa (`ed5cdc5`):** Chạy `tests/world092_r21_f07_samples_suite.luau` → **1 PASS, 4 FAIL** (`F07_T01` N=0 không có `INSUFFICIENT_SAMPLES` và báo `p50=0/p95=0`; `F07_T02` N=1 7068.46ms không báo `INSUFFICIENT_SAMPLES` và báo `p50=p95=7068.46ms`; `F07_T03` N=10 thiếu `sampleStatus="OK"`; `F07_T04` cách ly 4 bản đồ trượt).
- **Sau sửa (`73afe62`):** Chạy `tests/world092_r21_f07_samples_suite.luau` → **5 PASS, 0 FAIL** (kiểm tra nội dung thực tế của console `textLine`, HUD `hudSummary` <=150 ký tự, và `perfMemLine` cho 2, 3 và 12 frame đầu vào tương ứng N=0, N=1 7068.46ms, N=10 gồm spike 120ms, cùng cách ly 4 bản đồ).

## Kiểm thử **[SIMULATION / CLI]** (sau khi xuất `AutoQA` `buildHash=73afe62`)
Tổng **54/54 PASS (0 FAIL)** trên 9 bộ (49 test nền + 5 test F07 mới):
- `world092_r21_f07_samples_suite.luau`: **5/5 PASS**
- `world092_r2_four_maps_suite.luau`: **6/6 PASS** (F06 + 4 bản đồ + strict Enum)
- `world092_r1_fixes_suite.luau`: **5/5 PASS** (bảo toàn F01–F05, gồm `#hudSummary <= 150`)
- `world092_display_manifest_budget_suite.luau`: **7/7 PASS** (XML v4 `1835727` bytes, 15 ZIP HOLD, 0 cloud)
- `world091_pipeline_tdd.luau`: **10/10 PASS**
- `world091_cloud_129glb_suite.luau`: **3/3 PASS**
- `world091_corridor_qa_suite.luau`: **5/5 PASS**
- `world090_living_earth_suite.luau`: **7/7 PASS**
- `hongkong080_master_suite.luau`: **6/6 PASS**

## Trạng thái Play & lỗi còn mở
- **PLAY PENDING:** Không có Roblox Studio MCP (`client:list_mcp` trả rỗng) nên chưa chạy lại Roblox Studio Play thực tế trên bản `buildHash=73afe62`. Đề nghị Codex kiểm tra trực tiếp trên `build/TitanSync_World092_AutoQA.rbxlx` (`SHA256=EA22C3F745DF3D3794EE881E08987838E4254BE7DBC07FCFA581F9CE93ED9155`).
- Không phát hiện lỗi mới ở CLI. Vẫn giữ nguyên 0 cloud, không FullPBR, 15 ZIP HOLD.
