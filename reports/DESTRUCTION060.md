# TITAN SYNC — LOCALIZED BUILDING DESTRUCTION & STREET DAMAGE 0.6.0 (G04–G11)

- **Worktree / Nhánh:** `TITAN_WORLD060` (`feature/gemini-world060`)
- **Modules triển khai:**
  - [`LocalizedDestruction060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/LocalizedDestruction060.luau)
  - [`StreetProps060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/StreetProps060.luau)
  - [`VehicleCrush060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/VehicleCrush060.luau)
  - [`SurfaceDamage060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/SurfaceDamage060.luau)

---

## 1. Hệ thống Phá Hủy Công Trình Theo Vùng (`LocalizedDestruction060`)

### 1.1. Phân cấp cấu trúc 3 lớp & Ô mặt dựng
Mỗi công trình chiến đấu được quản lý theo cấu trúc:
`BuildingRecord → FloorGroups (1..N) → FacadeCells (4 mặt/tầng) → Support Graph`
- Trước va chạm: duy trì 1 vỏ nguyên vẹn (`IntactPart`) để tối thiểu hóa số Part Roblox.
- Khi bị đâm thủng (`DamageState ≥ 4`): kích hoạt marker lỗ thủng nội thất từ **bể đối tượng cố định** (`breachPool`: `24/48/72` theo `Lite/Balanced/Cinema`), **0 lần gọi `Instance.new` trong lúc chiến đấu**.

### 1.2. Bảng 7 Trạng Thái Ô Hư Hại (`0..6`) & Lịch Sử Tích Lũy (G05)
| State | Tên | Tỷ lệ `Integrity` | Hành vi chuẩn |
|---|---|---|---|
| `0` | `INTACT` | `≥ 92%` | Nguyên vẹn |
| `1` | `SCRATCHED` | `78–92%` | Xước bề mặt, chưa vỡ kính |
| `2` | `CRACKED` | `58–78%` | Vỡ kính **1 lần duy nhất** (`GlassShattered = true`), không bao giờ vỡ lại khi đánh tiếp |
| `3` | `LOCAL_DAMAGE` | `36–58%` | Nứt bê tông, giảm tỷ trọng chịu lực ô |
| `4` | `BREACHED` | `16–36%` | Thủng vỏ ngoài, lộ nội thất (`InteriorExposed = true`) |
| `5` | `PARTIAL_FAILURE` | `0–16%` | Đánh tiếp vào ô đã lộ nội thất làm xê dịch cấu kiện bên trong (`InteriorDisplaced = true`) |
| `6` | `COLLAPSED` | `0%` | Sụp đổ hoàn toàn ô / tầng |

### 1.3. Đồ Thị Chịu Lực Hướng Sự Kiện & Sập Tuần Tự (G06)
- **Nguyên tắc vàng:** Đụng nhẹ góc nhà (`T06`) chỉ chuyển công trình sang `LOCAL_DAMAGE` (`remSupport = 0.986`), **tuyệt đối không làm sập cả tòa nhà**. Đấm thủng tầng 6 (`T07`) chỉ thủng tầng 6 trong khi tầng 1 và tầng 10 vẫn nguyên vẹn (`F10_state = 0`).
- Chuỗi trạng thái ổn định: `STABLE → LOCAL_DAMAGE → DEGRADED → UNSTABLE (cảnh báo trước 1.35s) → PARTIAL_COLLAPSE / MAJOR_COLLAPSE → RUBBLE`.
- **Chặn chuỗi sập vô hạn:** `MAX_CASCADE_DEPTH = 2`, `MIN_CASCADE_ENERGY = 28.0`. Khi `B_ROW_1` đổ vào `B_ROW_2`, năng lượng suy giảm dần nên `B_ROW_5` giữ nguyên `STABLE` (`T16`).
- **0 Ghost Colliders:** Ngay khi chuyển `MAJOR_COLLAPSE` / `RUBBLE`, `IntactPart.CanCollide = false` và `RubblePart.CanCollide = true`; được kiểm toán liên tục bằng `auditGhostColliders()` (`0` lỗi trên toàn bộ `T01–T30`).
- **Event-Driven 100%:** Hàm `step(dt)` chỉ duyệt `activeQueue` (các tòa đang trong cảnh báo / đang sập), không quét thành phố nguyên vẹn mỗi khung hình.

---

## 2. Phản Ứng Riêng Cho 7 Nhóm Vật Thể Đường Phố (`StreetProps060` — G09)

1. **`StreetLamp`:** `Intact → Swaying → Bent → Fallen` (ngả theo hướng lực, chặn làn xe).
2. **`TrafficLight`:** `Intact → BentArm → PowerOffDropped` (báo hiệu giao lộ khẩn cấp).
3. **`StreetSign`:** `Intact → Bent → DetachedSliding`.
4. **`BarrierFence`:** `Intact → Dented → Broken` kèm đổ dây chuyền có giới hạn độ sâu (`depth < 2`).
5. **`Tree`:** `Intact → LeafShake → BranchSnapped → FallenStump`.
6. **`FireHydrant`:** `Intact → BrokenSpraying` (phun cột nước `12.0s` + vũng nước cục bộ) `→ DepletedDry`.
7. **`Transformer`:** `Intact → DentedArcing → BlackoutTriggered` (gửi mã `powerZoneId` làm sập điện khu vực tương ứng).

---

## 3. Biến Dạng Xe 5 Cấp & 8 Chất Liệu Mặt Đường (`VehicleCrush060`, `SurfaceDamage060` — G10, G11)

- **Xe cộ (`0..4`):** `0=NORMAL`, `1=LIGHT_DAMAGE`, `2=HEAVY_DAMAGE`, `3=CRUSHED` (nén phuộc `1.0`, bẹp mui `0.58`), `4=BURNING` (**chọn lọc** chỉ khi `ThermalLevel ≥ 0.72` và `energy ≥ 75`, không phải mọi xe chạm vào đều nổ — chứng minh ở `T22`: `4/10` xe cháy chọn lọc).
- **6 chế độ va chạm:** `StepFront`, `StepCenter`, `KickSide`, `ShockwavePush`, `DebrisCrush`, `WaterPlunge`.
- **8 chất liệu mặt đường:** `Asphalt`, `Concrete`, `Metal`, `Sand`, `Mud`, `Grass`, `Rock`, `ShallowWater` với 4 loại vết (`Footprint`, `SprintCrack`, `FallCrater`, `SlideTrench`), bể vòng tròn cố định (`24/48/72`).

---

## 4. Kết Quả Kiểm Thử Tự Động (`T01–T30`)

Chạy thực tế bằng Lune (`lune run tests/world060_destruction_t01_t30`) ngày 29/12/2026:
- **Tổng kết:** **30/30 PASS (0 FAIL)** — log chi tiết tại [`world060_t01_t30_results.json`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/reports/world060_t01_t30_results.json).
- **Lưu ý trung thực:** Các bài test trên là mô phỏng đầu cuối trên Lune CLI và render minh họa Blender; chưa chạy trực tiếp trong Roblox Studio Play Mode.
