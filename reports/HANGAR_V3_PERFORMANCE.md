# TITAN SYNC — SHATTERDOCK 07 HANGAR V3.0: BÁO CÁO HIỆU NĂNG, NGÂN SÁCH TÀI NGUYÊN & STRESS TEST

> **Phân biệt môi trường đo đạc:** Toàn bộ số liệu dưới đây đo trực tiếp từ **Blender 5.3 Mesh/Export Audit**, **Lune Headless Simulation (`tests/hangar_v3.luau`)** và tệp xuất **`build/QA_Hangar_V3.rbxlx`**. **KHÔNG tuyên bố chỉ số FPS Roblox Studio** vì chưa chạy Roblox Studio Live MicroProfiler trên máy mục tiêu.

---

## 1. Ngân Sách Tam Giác & Kiểm Chứng Round-Trip Modular Kit V3 (`art/hangar_v3/exports/`)

Nguồn dữ liệu máy đọc: `art/hangar_v3/exports/hangar_v3_kit_roundtrip.json`

| Bộ tài sản (Asset) | LOD0 (tris) | LOD1 (tris) | Giảm LOD1 | COL (tris) | Round-Trip GLB | Kích thước X×Y×Z (studs) | Ghi chú nhập Roblox Studio (`≤10k tris/MeshPart`) |
|---|---:|---:|---:|---:|---|---|---|
| `WeldingArm_6DOF_V3` | **1,680** | 756 | -55.0% | 12 | **PASS** (`1,680t`, 6 mats) | `6.58 × 5.20 × 3.85` | Sẵn sàng nhập thẳng 1 MeshPart (`< 10k`) |
| `DoubleGirderCrane_V3` | **2,212** | 990 | -55.2% | 12 | **PASS** (`2,212t`, 6 mats) | `54.20 × 6.33 × 17.64` | Sẵn sàng nhập thẳng 1 MeshPart (`< 10k`) |
| `PipeNetwork_Umbilicals_V3` | **6,400** | 2,880 | -55.0% | 12 | **PASS** (`6,400t`, 7 mats) | `52.24 × 58.00 × 26.45` | Sẵn sàng nhập thẳng 1 MeshPart (`< 10k`) |
| `HBeamPortal_V3` | **7,456** | 3,110 | -58.3% | 12 | **PASS** (`7,456t`, 5 mats) | `64.10 × 74.00 × 52.90` | Sẵn sàng nhập thẳng 1 MeshPart (`< 10k`) |
| `CatwalkModule_V3` *(gộp cả 6 tầng)* | 30,796 | 13,252 | -57.0% | 12 | **PASS** (`30,796t`, 6 mats) | `47.42 × 38.06 × 31.00` | Gồm 6 tầng + 10 cầu thang; khuyến nghị tách riêng từng tầng (~5,100t/tầng) khi upload Studio |
| `TechCrew_PPE_V3` *(gộp cả 16 kỹ sư)* | 24,312 | 10,938 | -55.0% | 12 | **PASS** (`24,312t`, 6 mats) | `37.27 × 22.71 × 31.00` | Gồm 16 kỹ sư smooth; mỗi kỹ sư đơn chỉ `~1,520 tris`, nên nhân bản 1 MeshPart gốc trong Studio |

---

## 2. Ngân Sách Runtime & Place QA (`build/QA_Hangar_V3.rbxlx`)

Nguồn dữ liệu máy đọc: `reports/hangar_v3_qa_place_stats.json` & `reports/hangar_v3_test_results.json`

| Chỉ số kỹ thuật | Kết quả đo thực tế | Mục tiêu thiết kế | Đánh giá |
|---|---:|---:|---|
| Tổng `Instance` khởi tạo `HangarEnvironment:Initialize()` | **327** | `< 450` | **ĐẠT** |
| Số `Part` hiển thị trong `QA_Hangar_V3.rbxlx` (đã gồm proxy TS01) | **258** | `< 400` | **ĐẠT** |
| Số `Light` hoạt động (`Cinema`) / có `Shadows = true` | **10** / **2** | `≤ 12` / `≤ 2` | **ĐẠT** (chỉ 2 đèn trần chính đổ bóng trên `Cinema`; `0` shadow light trên `Balanced`/`Lite`) |
| Runtime `Instance.new` phát sinh trong 120+ chu kỳ stress test | **0** | **0** | **ĐẠT TUYỆT ĐỐI** (100% object pooling) |
| Số `Instance` rò rỉ sau `Destroy()` | **0** (`created=517, destroyed=515`, chỉ còn `Workspace` & `Lighting`) | **0** | **ĐẠT TUYỆT ĐỐI** |
| Dung lượng place độc lập `build/QA_Hangar_V3.rbxlx` | **333,872 bytes** (~326 KB) | `< 2 MB` | **ĐẠT** |

---

## 3. Phân Cấp Hiệu Năng 3 Chế Độ (`Cinema` / `Balanced` / `Lite` + `reduceFx`)

| Hệ thống con | `Cinema` (PC cao) | `Balanced` (i5-12450H / Intel UHD mặc định) | `Lite` (Mobile / máy yếu) | Khi bật `reduceFx = true` |
|---|---|---|---|---|
| **IndustrialLighting** | 4 đèn trần + Rim + Gate + 2 Alarm, 2 Shadow lights | 4 đèn trần + Rim + Gate, 0 Shadow lights | 2 đèn trần + Gate + 1 Alarm, 0 Shadow lights | Tắt nhấp nháy đèn báo động & rung sụt áp |
| **WeldingFX (7 lớp, Pool 54 Part)** | 100% hạt tia lửa (tối đa 44) + 8 làn khói, 4 bậc LOD (`12/38/90/90+ studs`) | 72% hạt tia lửa + 5 làn khói | 38% hạt tia lửa, tắt khói (0), giảm bán kính đèn hàn `18 studs` | Cắt tiếp 55% mật độ tia lửa, giữ sáng đều ổn định |
| **MaintenanceWorkers** | Đủ 7 vai trò PPE | 5 vai trò chính | 3 vai trò tiền cảnh/hố | Giữ nguyên |

---

## 4. Kết Quả Stress Test Tự Động (`lune run tests/hangar_v3` — 11/11 PASS)

| Mã kiểm thử | Kịch bản kiểm chứng | Trạng thái | Bằng chứng đo được |
|---|---|---|---|
| `T01_InitializeFast` | Khởi tạo nhanh toàn bộ Shatterdock 07 | **PASS** | `allocated=327` |
| `T02_30xRepairCycles` | 30 chu kỳ `PostBattleRepair` + `HeavyRepair` liên tục | **PASS** | `events=330`, 0 tia hàn treo |
| `T03_30xStartupCycles` | 30 chu kỳ `FirstStartup` + `QuickDeployment` liên tục | **PASS** | `events=330`, sàn rút sạch, cửa mở `>22u` |
| `T04_30xGateCycles` | 30 chu kỳ đóng/mở cổng triển khai bọc thép | **PASS** | `clearWidth>=33` khi mở, `0` khi reset |
| `T05_30xSkipMidAnim` | 30 lần bấm `Skip` đúng lúc đang hàn, đang cẩu giáp, đang khởi động lò | **PASS** | 0 tia hàn/tay máy treo, sàn rút, cửa mở sạch |
| `T06_MidAnimResetAndMechSwap` | Đổi robot giữa trận bảo dưỡng (`Gipsy → Striker → Atlas → Hunter`) + `Reset` đột ngột | **PASS** | 4/4 chuyển sạch, cẩu về `Idle` |
| `T07_QualityTierScaling` | Chuyển nóng `Cinema → Balanced → Lite + reduceFx` | **PASS** | Số kỹ sư co giãn đúng `7 → 5 → 3` |
| `T08_ZeroRuntimeAlloc` | Kiểm toán tạo `Instance.new` trong suốt 120+ chu kỳ runtime | **PASS** | `runtime Instance.new delta = 0` |
| `T09_DualDropAndDisconnect` | Triển khai biển 2 người Dual (8 trực thăng) + người 2 rớt mạng giữa chuyến | **PASS** | `dual=8 → afterDC=4`, `splashes=1`, `allocDelta=0` |
| `T10_UnitClearanceAndSubsystems` | Kiểm khoảng hở cầu `>=2.5u`, LOD hàn 1→4, IK tay máy, móc cẩu bám `ChestArmor` | **PASS** | `extClear=3.5u`, `retClear=8.9u`, `lod=1->4`, `arm=Welding`, `crane=ChestArmor` |
| `T11_ZeroLeakDestroy` | Hủy hoàn toàn `HangarEnvironment` & `DeploymentEnvironment` | **PASS** | `created=517`, `destroyed=515`, `leaked=0` |

**Phần còn chờ kiểm thử thực tế:** `[PENDING STUDIO LIVE PROFILER]` — Cần Codex mở `build/QA_Hangar_V3.rbxlx` trong Roblox Studio để đo FPS thực tế (mục tiêu 60 FPS PC / 30 FPS Lite) và kiểm tra MicroProfiler trên Intel UHD Graphics.
