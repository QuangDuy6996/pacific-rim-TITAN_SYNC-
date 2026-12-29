# TITAN SYNC — WORLD ↔ COMBAT EVENT CONTRACT 0.6.0 (G20)

- **Phiên bản Contract:** `0.6.0`
- **Tác giả / Nhánh:** Gemini (`TITAN_WORLD060`, nhánh `feature/gemini-world060`)
- **Module triển khai:** [`WorldCombatAdapter060.luau`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/src/client/WorldCombatAdapter060.luau)
- **Kiểm tra trước khi tạo:** Đã xác minh không tồn tại `COMBAT_WORLD_CONTRACT060.md` trong `TITAN_WORLD050`, `TITAN_INTEGRATION050` hay `TITAN_ASSETLAB060`; tài liệu này là đặc tả độc lập chính thức để Claude (Combat/Mech/Kaiju) và Codex (Server/Networking) tích hợp sạch không cần coupling mã nguồn nội bộ.

---

## 1. Kiến trúc tách biệt (Zero Coupling)

Hệ thống môi trường `World060` **KHÔNG** gọi trực tiếp vào `Battle.luau`, `Rig.luau`, `HeroRig.luau`, `Enemy.luau` hay `Boss.luau`. Mọi tương tác chiến đấu gửi vào thế giới đi qua một cổng duy nhất:

```lua
local result = adapter:dispatchEvent(payload: CombatWorldEventPayload)
```

Nhờ vậy:
1. Claude có thể thay đổi toàn bộ khung xương Mech, Kaiju, đòn đánh hoặc animation mà không làm vỡ hệ thống phá hủy môi trường.
2. Môi trường `World060` vẫn tự kiểm thử đầy đủ bằng `WorldCombatAdapter060.makeMockEvent(...)` (`MockEventEmitter`) trong `tests/world060_destruction_t01_t30.luau` và `build/TitanSync_DestructionLab060.rbxlx`.

---

## 2. Đặc tả 14 Trường Trừu Tượng (Abstract Payload Schema)

| STT | Tên trường | Kiểu Luau | Phạm vi / Giá trị hợp lệ | Ý nghĩa môi trường |
|---|---|---|---|---|
| 1 | `EventType` | `CombatWorldEventType` | 1 trong 19 sự kiện chuẩn bên dưới | Định tuyến sang hệ phá hủy / prop / xe / mặt nước / dân cư |
| 2 | `EntityId` | `string` | Không rỗng (vd `"TS01_LEFT"`, `"KAIJU_BOSS"`) | Nhãn định danh thực thể tạo sự kiện (dedup danger zone) |
| 3 | `EntityClass` | `string` | `"LightMech"`, `"HeavyMech"`, `"SuperHeavyMech"`, `"KaijuMedium"`, `"KaijuBoss"`, `"Projectile"`, `"Debris"` | Phân tầng cường độ rung, âm thanh và phản ứng giao thông |
| 4 | `Position` | `Vector3` | Tọa độ thế giới (studs) | Tâm va chạm / điểm đặt chân / tâm nổ |
| 5 | `Direction` | `Vector3` | Vector hướng đơn vị | Hướng đổ cột đèn, hướng văng xe, hướng đổ sập công trình |
| 6 | `Velocity` | `Vector3` | Vector vận tốc (studs/s) | Tốc độ trượt / lực hất ngang |
| 7 | `MassClass` | `string` | `"Light"` (`0.72×`), `"Medium"` (`1.0×`), `"Heavy"` (`1.38×`), `"Colossal"` (`1.85×`) | Hệ số nhân động năng lên mặt dựng và mặt đường |
| 8 | `Energy` | `number` | `≥ 0` (chuẩn gameplay `10..500`) | Năng lượng hư hại trừu tượng (không lấy công thức sát thương HP) |
| 9 | `Radius` | `number` | `> 0` (studs) | Bán kính ảnh hưởng tới ô mặt dựng, prop đường phố và phương tiện |
| 10 | `ContactArea` | `number` | `≥ 0` (studs²) | Diện tích vết chân / hố va chạm / rãnh trượt trên đường |
| 11 | `ThermalLevel` | `number` | `0.0..1.0` (`≥ 0.72` mới được châm cháy chọn lọc) | Quyết định có phát sinh lửa/nổ nhiệt hay chỉ tia lửa cơ khí |
| 12 | `ElectricLevel` | `number` | `0.0..1.0` (`≥ 0.60` có thể nhảy aptomat khu vực) | Kích hoạt hồ quang điện và mất điện cục bộ theo quận |
| 13 | `WaterInteraction` | `boolean` | `true` / `false` | Kích hoạt sóng lan tỏa mặt nước & bọt bắn ven biển / Vịnh Hạ Long |
| 14 | `Timestamp` | `number` | Giây mô phỏng (`simTime`) | Đồng bộ thứ tự sự kiện giữa 2 client và replay |

*(Hai trường tùy chọn mở rộng: `EndPosition: Vector3?` cho sự kiện quét đường dài như `BodySlide`/`TailSweep`/`SwordSlash`/`EnergyBeam`, và `SurfaceMaterial: string?` cho 8 loại bề mặt đường.)*

---

## 3. Bảng 19 Sự Kiện Chuẩn (`SUPPORTED_EVENTS`)

| # | EventType | Phản ứng Destruction / Surface | Phản ứng Props / Traffic / Civilian | VFX & Audio kích hoạt |
|---|---|---|---|---|
| 1 | `FootPlant` | Dấu chân nông trên 8 chất liệu đường | Rung nhẹ đèn đường, đẩy nhẹ xe lân cận | `DustCloud` / `WaterSpray`, `HeavyFootstep` |
| 2 | `HeavyStep` | Nứt mặt đường sâu, `StepFront` lên xe dưới chân | Bẻ cong cột đèn gần, bật vùng nguy hiểm sơ tán | `DustCloud`, `HeavyFootstep` |
| 3 | `SprintStep` | Rãnh nứt tốc độ cao (`SprintCrack`) | Xe phanh gấp, dân cư chuyển trạng thái `ALERTED` | `DustCloud`, `HeavyFootstep` |
| 4 | `JumpLaunch` | Lực đẩy xuống mặt đường | Rung cây & biển báo xung quanh | `DustCloud`, `HeavyFootstep` |
| 5 | `LandingImpact` | Hố lún (`FallCrater`), ép `StepCenter` xe, hư hại cục bộ công trình gần | Xung gió `WindImpulse`, sơ tán diện rộng | `DustCloud`, `HeavyFootstep`, `WindImpulse` |
| 6 | `BodySlide` | Rãnh trượt liên tục (`stampSlideTrack`), cào xước mặt dựng dọc đường trượt | Quét gãy prop, hất ngang xe (`KickSide`), còi cảnh báo | `Sparks`/`Fire`, `DustCloud`, `ConcreteCrack` |
| 7 | `BodyRoll` | Vệt lăn dài, hư hại nhiều tòa nhà dọc quỹ đạo | Xô đổ rào chắn, hất xe sang lề | `DustCloud`, `ConcreteCrack` |
| 8 | `WallSlam` | Thủng cục bộ vùng va chạm (mở lộ nội thất), cập nhật Support Graph | Đánh sập đèn gần, phát cảnh báo sơ tán nếu đường bị chắn | `GlassShatter`, `ConcreteDebris`, `DustCloud` |
| 9 | `BuildingImpact` | Giảm `Integrity` theo ô mặt dựng (`0..6`), không làm sập cả tòa nếu chạm nhẹ | Phản ứng đèn/biển/vòi cứu hỏa lân cận | `GlassShatter`, `ConcreteCrack` |
| 10 | `PunchShockwave` | Sóng xung kích vỡ kính bán kính rộng | Xô đẩy xe (`ShockwavePush`), rung đèn | `GlassShatter`, `DustCloud` |
| 11 | `SwordSlash` | Vệt chém dọc `Position -> EndPosition` trên mặt dựng | Cắt đứt cột đèn / trụ tín hiệu giao thông | `Sparks`, `ConcreteCrack` |
| 12 | `TailSweep` | Quét ngang giao lộ, cào góc công trình | Gãy đèn giao thông (`PowerOffDropped`), hất xe `KickSide` | `Sparks`, `DustCloud`, `ConcreteCrack` |
| 13 | `EnergyBeam` | Đốt nóng mặt dựng dọc chùm tia (`ThermalLevel` cao) | Châm lửa chọn lọc, hồ quang điện | `Fire`, `TransformerArc` |
| 14 | `PlasmaBlast` | Hư hại lớn vùng lõi, kích hoạt `UNSTABLE` nếu phá hỏng cột chịu lực tầng thấp | Nổ xung gió, cháy chọn lọc xe, mất điện nếu `ElectricLevel ≥ 0.6` | `Explosions`, `Fire`, `Smoke`, `WindImpulse` |
| 15 | `VehicleContact` | Áp dụng 1 trong 6 chế độ va chạm xe (`StepFront`/`StepCenter`/`KickSide`/`WaterPlunge`...) | Phát tia lửa kim loại, cháy chọn lọc | `Sparks`, `Fire` (chọn lọc), `CarCrush` |
| 16 | `WaterEntry` | Tạo sóng lan tỏa mặt biển + dấu vết `ShallowWater` | Xe ven bến rơi nước (`WaterPlunge`) | `WaterSpray`, `WaveCrash` |
| 17 | `WaterExit` | Sóng hồi lưu & bọt nước | Bọt nước bắn lên cầu cảng | `WaterSpray`, `WaveCrash` |
| 18 | `KaijuRoar` | Chỉ rung/vỡ kính nhẹ (tuyệt đối không làm sập nhà) | Báo động cấp 2 toàn khu vực (`triggerAlert(2)`), giao thông khẩn cấp | `WindImpulse`, `EmergencySiren` |
| 19 | `DetachedPartImpact` | Mảnh vỡ/bộ phận rơi gây `DebrisCrush` xe & hư hại cục bộ tòa nhà | Chặn tuyến đường nếu mảnh vỡ lớn | `ConcreteDebris`, `DustCloud`, `CarCrush` |

---

## 4. Đồng bộ Mạng & Tái Kết Nối (State-Compressed Sync)

- **Không bao giờ** gửi `CFrame` từng mảnh vỡ qua RemoteEvent.
- Máy chủ / Host xuất gói trạng thái nén qua `adapter:exportSnapshot()` gồm: trạng thái ổn định công trình + bảng ô `DamageState > 0`, trạng thái prop bị tác động, trạng thái xe `0..4`, trạng thái lưới điện từng quận, và snapshot thời tiết/dân cư.
- Client thứ 2 hoặc người chơi vào muộn (Late-Join) khôi phục chính xác trạng thái chiến trường bằng `adapter:applySnapshot(snap)` — đã chứng minh 100% PASS ở `T25` và `T26` (`reports/world060_t01_t30_results.json`).
