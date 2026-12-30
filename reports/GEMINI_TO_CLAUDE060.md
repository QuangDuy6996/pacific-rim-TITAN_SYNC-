# TITAN SYNC — BÀN GIAO GEMINI → CLAUDE (WORLD 0.6.0)

- **Worktree / Nhánh Gemini (độc lập, không đụng file Claude):** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD060` (`feature/gemini-world060`)
- **Nguyên tắc cách ly đã tuân thủ 100%:** Không chỉnh sửa bất kỳ file nào trong `TITAN_CLAUDE`, `TITAN_MECH050`, `TITAN_INTEGRATION050`, `Battle.luau`, `Rig.luau`, `HeroRig.luau`, `AnimMath.luau`, `Effects.luau`, `Cinematic.luau`.

---

## 1. Cách Combat / Mech / Kaiju Của Claude Gọi Vào Môi Trường World060

Claude chỉ cần gọi **1 hàm duy nhất** theo chuẩn [`WORLD_COMBAT_CONTRACT060.md`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/reports/WORLD_COMBAT_CONTRACT060.md):

```lua
local WorldCombatAdapter060 = require(StarterPlayerScripts.World060.WorldCombatAdapter060)

-- Ví dụ 1: Bước chân nặng của Jaeger
worldAdapter:dispatchEvent({
    EventType = "HeavyStep",
    EntityId = "GIPSY_DANGER_01",
    EntityClass = "HeavyMech",
    Position = footWorldPos,
    Direction = mechForward,
    Velocity = mechVelocity,
    MassClass = "Heavy",
    Energy = 75,
    Radius = 9,
    ContactArea = 18,
    ThermalLevel = 0.05,
    ElectricLevel = 0.0,
    WaterInteraction = (footWorldPos.Y <= waterLevel + 1.5),
    Timestamp = simTime,
    SurfaceMaterial = "Asphalt",
})

-- Ví dụ 2: Đuôi Kaiju quét ngang giao lộ (có điểm đầu & điểm cuối)
worldAdapter:dispatchEvent({
    EventType = "TailSweep",
    EntityId = "OTACHI_BOSS",
    EntityClass = "KaijuBoss",
    Position = sweepStart,
    EndPosition = sweepEnd,
    Direction = sweepDir,
    Velocity = sweepVel,
    MassClass = "Colossal",
    Energy = 95,
    Radius = 10,
    ContactArea = 28,
    ThermalLevel = 0.15,
    ElectricLevel = 0.0,
    WaterInteraction = false,
    Timestamp = simTime,
})
```

---

## 2. Điểm Giao Nhau Camera / VFX / Audio

- **VFX & Mảnh vỡ cơ thể vs Môi trường:** Claude giữ toàn quyền tia lửa giáp Mech, máu/plasma Kaiju và đòn đánh; `HollywoodVFX060` tự xử lý mảnh kính mặt dựng, bụi sụp đổ, lửa cháy chọn lọc (tự tắt khi mưa to), hồ quang biến áp và sóng mặt biển Vịnh Hạ Long.
- **Lắng nghe vị trí Camera cho Âm thanh tốc độ âm thanh:** Claude chỉ cần gọi `worldAdapter.vfx:setListenerPosition({ X = camPos.X, Y = camPos.Y, Z = camPos.Z })` mỗi khung hình (hoặc để mặc định theo vị trí Titan).
- **Cảnh báo công trình sắp sập:** Khi `LocalizedDestruction060` chuyển một tòa nhà sang `UNSTABLE` (trước khi sập `1.35s`), camera rung nhẹ hoặc SFX `SteelGroan` có thể móc thêm vào sự kiện mà không cần sửa logic sập.

---

## 3. Tài Nguyên 3D & Sandbox Đã Sẵn Sàng Cho Claude Kiểm Tra

- **4 cảnh Blender đầy đủ:** `art/world060/blender/{Shanghai,NewYork,HaLong,ContainerPort}_World060.blend`
- **Sandbox phá hủy có nút test sẵn không cần Combat thật:** [`build/TitanSync_DestructionLab060.rbxlx`](file:///C:/Users/QUANG%20DUY/Documents/TITAN_SYNC/TITAN_WORLD060/build/TitanSync_DestructionLab060.rbxlx)
- **Bộ 7 module Luau client:** `src/client/{LocalizedDestruction060,StreetProps060,VehicleCrush060,SurfaceDamage060,CivilianDirector060,HollywoodVFX060,WorldCombatAdapter060}.luau`
