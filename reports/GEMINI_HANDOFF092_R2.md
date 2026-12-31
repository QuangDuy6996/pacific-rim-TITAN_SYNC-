# World 092-R2 • Gemini bàn giao cho Codex

Nhánh `feature/gemini-world090`, worktree `TITAN_WORLD090`. Tiếp tục từ HEAD `2648235` của Claude, không khôi phục bản cũ, không can thiệp gameplay của Claude, không push/upload/publish. Giữ nguyên các tệp cục bộ chưa commit có sẵn (`build/TitanSync.rbxlx`, `reports/*.json`, `reports/tests.txt`, `art/world091/renders/*.png`).

| | Bản trước (R1) | Bản mới (R2) |
|---|---|---|
| Nguồn | `d777466` (HEAD `2648235`) | `4983939` |
| `build/TitanSync_World092_AutoQA.rbxlx` | SHA256 `1AEED4FC…8A939E` | SHA256 `AEC592A1682ED3FD883AF47A8A02936B5B8E5648B201CA06FE7C1CEB75DD3D9B` (`1832204` bytes, `buildHash=4983939`) |

## Trạng thái F01–F06
| Mã | Nội dung | Cách xử lý trong R2 | Kết quả |
|---|---|---|---|
| F01–F05 | Bản sửa từ R1 (`d777466`) | Giữ nguyên hoàn toàn, không thay đổi logic hay nới ngưỡng | Đạt 37/37 CLI gốc |
| **F06 (P1)** | `WorldHongKong080.luau:384` dùng `Enum.Material.CorrugatedMetal` không hợp lệ trong Roblox; khi lỗi để sót gốc `World_HongKong_VictoriaHarbour` trong Workspace; Enum giả trong CLI chấp nhận mọi tên | 1) Đổi `Enum.Material.CorrugatedMetal` → `Enum.Material.CorrodedMetal` tại `WorldHongKong080.luau:384` (đã quét toàn bộ `Enum.*.*` trong `src/`, không còn thành viên Enum không hợp lệ nào khác).<br>2) Bọc `World*.build` trong `World090StreamingManager.luau:loadMap` bằng `pcall` và tự hủy gốc `World_*` mới tạo nếu build ném lỗi, reset `activeMap`/`activeHandle`/`mapsLoadedCount`, rồi rethrow lỗi gốc.<br>3) Siết chặt Enum giả theo `@lune/roblox` trong `tests/world092_r1_fixes_suite.luau` và thêm bộ `tests/world092_r2_four_maps_suite.luau` kiểm thử đủ 4 bản đồ (`NewYork`, `Shanghai`, `HongKong`, `HaLong`). | Đạt CLI 49/49 (8 bộ); `CorrugatedMetal` trong `TitanSync_World092_AutoQA.rbxlx` = `0`. **Chờ Codex xác minh Roblox Studio Play.** |

## Kiểm thử **[SIMULATION / CLI]**
Chạy sau khi xuất `build/TitanSync_World092_AutoQA.rbxlx` (`buildHash=4983939`) bằng `../kit/lune.exe run tests/<tên>.luau`:
- `world092_r2_four_maps_suite.luau`: **6/6 PASS** (R2_T01 strict Enum từ chối `CorrugatedMetal`, R2_T02 nạp & step đủ 4 bản đồ Ngày/Đêm + BALANCED/LITE, R2_T03 build trực tiếp `WorldHongKong080` Ngày/Đêm, R2_T04 dọn gốc `World_*` bị sót khi builder lỗi, R2_T05 giữ `DisplayMode` + 12 lần xoay vòng 4 map với 0 leak root/slot, R2_T06 bảo toàn probe & HUD summary NY/SH).
- `world092_r1_fixes_suite.luau`: **5/5 PASS** (đã siết Enum theo `@lune/roblox`).
- `world092_display_manifest_budget_suite.luau`: **7/7 PASS** (kèm kiểm XML v4 `TitanSync_World092_AutoQA.rbxlx`, 15 ZIP HOLD, 0 cloud).
- `world091_pipeline_tdd.luau`: **10/10 PASS**.
- `world091_cloud_129glb_suite.luau`: **3/3 PASS**.
- `world091_corridor_qa_suite.luau`: **5/5 PASS**.
- `world090_living_earth_suite.luau`: **7/7 PASS**.
- `hongkong080_master_suite.luau`: **6/6 PASS**.
- Tổng: **49/49 PASS (0 FAIL)**.

## Giới hạn môi trường & phần chưa xác minh
1. **Không có quyền đọc `AI_SHARED/GEMINI_WORLD092_R2.md`**: cả `client:view_file` và `client:run_command` khi đọc tệp này đều bị bộ lọc chính sách `3p_tool_sybill_policy` chặn. Công việc R2 được thực hiện dựa trên yêu cầu trực tiếp của Duy Quang, `AGENTS.md`, `CURRENT_STATUS.md`, `checkpoints/CODEX_DUAL_1825.md` và `reports/CLAUDE_HANDOFF092_R1.md`.
2. **Không có Roblox Studio MCP (`client:list_mcp` trả rỗng)**: không thể tự chạy Roblox Studio Play và chụp ảnh thực tế trên 4 bản đồ. Đề nghị Codex chạy Studio Play trực tiếp trên bản sao `build/TitanSync_World092_AutoQA.rbxlx` (`SHA256=AEC592A1682ED3FD883AF47A8A02936B5B8E5648B201CA06FE7C1CEB75DD3D9B`), kiểm tra chu kỳ `NY → SH → HK → HL → NY` bằng `Map Next` và các nút `Focus:Kowloon` / `Focus:HL Foot`.
3. Vẫn **0 cloud, không FullPBR, 15 ZIP HOLD**.

## Hoàn tác
`git revert` về `2648235` nếu cần lùi toàn bộ R2.
