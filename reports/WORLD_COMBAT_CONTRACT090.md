# WORLD COMBAT CONTRACT 0.9.0 — GIAO DIỆN CLAUDE → MÔI TRƯỜNG (`WORLD_COMBAT_CONTRACT090`)

- **Module triển khai:** [`src/client/WorldCombatContract090.luau`](../src/client/WorldCombatContract090.luau)
- **Kiểm thử mock độc lập:** [`tests/world090_living_earth_suite.luau`](../tests/world090_living_earth_suite.luau) (`W090_T05_ClaudeCombatContract13EventsAndDedup` — **PASS**)
- **Cam kết không xung đột:** Không tạo `RemoteEvent` mới, không sửa công thức sát thương/AI/rig/animation/camera của Claude, khử trùng theo `eventId` (vòng 512 ID), `0 runtime Instance.new`.

## 1. Danh Sách 13 Sự Kiện Chuẩn Hóa (Tương Thích Ngược 0.7.0 / 0.8.0)

| # | Hàm chuẩn 0.9.0 | Alias tương thích ngược (`dispatch`) | Đích định tuyến trong môi trường |
|---|---|---|---|
| 1 | `OnFootContact` | `FootPlant`, `FootImpact`, `HeavyStep` | Nứt mặt đường (`applyRoadImpact`) + sóng bước chân dưới nước (`HaLongDynamicWater080`) |
| 2 | `OnWaterDisplacement` | — | Dịch chuyển mặt nước theo vận tốc/thể tích (`HaLongDynamicWater080`) |
| 3 | `OnBodyImpact` | `BodySlam` | Phá hủy công trình cục bộ (`ProgressiveDestruction090`) + sơ tán dân/đổi tuyến xe |
| 4 | `OnHeavyLanding` | `HeavyLanding`, `DeploymentDrop` | Hố mặt đường hoặc đợt sóng thứ hai (`WaterEntry`) |
| 5 | `OnStructureImpact` | `BuildingImpact`, `FacadeBreach` | Phá hủy theo đúng tầng (`floors[hitFloor]`, trạng thái `0..9`, yêu cầu `confirmed == true` để sập) |
| 6 | `OnVehicleImpact` | — | Biến dạng 22 nhóm vật thể đường phố (`applyPropImpact`, chạm nhẹ không nổ) |
| 7 | `OnGroundSlam` | — | Hố va chạm mặt đường + sóng xung kích nếu gần mực nước |
| 8 | `OnGrappleThrow` | `GrappleThrow` | Đánh khối đế công trình (`ProgressiveDestruction090` + `HongKongLivingCity080`) |
| 9 | `OnRotorWash` | `RotorDownwash` | Gió cánh quạt nén mặt nước (`Sweep`) |
| 10 | `OnProjectileImpact` | `Explosion` | Hư hại mặt dựng cục bộ & mảnh vỡ có trần `debrisCap` |
| 11 | `OnBuildingCollapse` | — | Kích hoạt trạng thái mất ổn định / sập công trình đã xác nhận |
| 12 | `OnActorEnterWater` | `WaterEntry` | Vành nước vương miện (`Fall`) + giọt trọng lực + tàu lắc trễ |
| 13 | `OnActorExitWater` | `WaterExit` | Dòng nước rút & sóng mặt nước rời khỏi vùng ngập |

## 2. Cấu Trúc Payload Chuẩn 12 Trường
```lua
type EnvEventPayload090 = {
    eventId: string,        -- Khử trùng bắt buộc
    timestamp: number,      -- Giây
    position: Vector3,      -- World-space
    normal: Vector3,        -- Pháp tuyến mặt tiếp xúc
    direction: Vector3,     -- Hướng lực
    speed: number,          -- Tốc độ (stud/s)
    effectiveMass: number,  -- Khối lượng hiệu dụng (tấn)
    radius: number,         -- Bán kính ảnh hưởng
    magnitude: number,      -- Cường độ xung lực
    material: string,       -- "Water" | "Concrete" | "Glass" | "Asphalt" | "Steel"
    actorId: string,        -- "Titan" | "Kaiju" | ...
    targetId: string?,      -- BuildingId hoặc PropId
    confirmed: boolean?,    -- Cờ xác thực server (bắt buộc true cho sập công trình)
}
```

## 3. Ví Dụ Tích Hợp Ngắn Cho Claude (`CombatWorld.attach`)
```lua
local Contract090 = require(client.WorldCombatContract090)
local envBus = Contract090.new({ destruction = progDest, water = dynWater, hkLiving = hk.living })
-- Gọi trực tiếp theo tên 0.9.0:
envBus:OnStructureImpact({
    eventId = hitId, timestamp = now, position = hitPos, normal = hitNorm, direction = hitDir,
    speed = 28, effectiveMass = 1980, radius = 14, magnitude = 145, material = "Glass",
    actorId = "Titan", targetId = "HK_FacetTower_E", confirmed = serverConfirmed,
})
-- Hoặc giữ nguyên lệnh gọi cũ v0.7/0.8:
envBus:dispatch("FootPlant", payload070)
```
