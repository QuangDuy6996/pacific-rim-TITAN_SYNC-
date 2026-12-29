# TITAN SYNC 0.6.0 • Hợp đồng sự kiện chiến đấu gửi sang thế giới

Nhánh `qa/claude-master060`. Mã: `src/client/CombatWorld.luau`. Bài thử: `lune run tests/world060`.
Hợp đồng này đi cặp với `WORLD_COMBAT_CONTRACT060.md` của Gemini (nhánh `feature/gemini-world060`). Phía chiến đấu chỉ kể chuyện gì vừa xảy ra, phía thế giới tự quyết đường, nhà, xe, biển phản ứng ra sao. Không bên nào đọc mã nội bộ của bên kia.

## Hai loại sự kiện
| `confirmed` | Nguồn | `eventId` | Dùng cho |
|---|---|---|---|
| `true` | Dòng `m.blow` hoặc `e.blow` trong snapshot máy chủ | Giống nhau ở mọi máy khách, ví dụ `bmech1>foe:42` | Mọi thứ có hậu quả: nhà vỡ, đường chặn, điểm sơ tán |
| `false` | Hình ảnh của riêng máy khách này | `sfoe:17` cho bước chân, `l208` cho phần còn lại | Bụi, bọt, rung, tiếng động |

Không sự kiện nào đổi máu, sát thương hay kết quả trận. Phần thế giới nằm trên máy chủ nên đọc thẳng `s.m[i].blow` và `s.enemy.blow`, không đợi máy khách.

## 15 trường, luôn có đủ
| Trường | Kiểu | Ý nghĩa |
|---|---|---|
| `eventId` | string | Khóa chống lặp |
| `timestamp` | number | Giờ của trận (giây), cùng đồng hồ với snapshot |
| `sourceId`, `targetId` | string | `mech1`, `mech2`, `foe`, `world`; `targetId` rỗng khi không có |
| `position`, `normal` | Vector3 | Điểm chạm thật và pháp tuyến, tọa độ thế giới |
| `velocity`, `direction` | Vector3 | Vận tốc của thứ va chạm (studs/s) và hướng lực (đơn vị) |
| `massClass`, `impactClass` | `Light`, `Medium`, `Heavy`, `Colossal` | Khối lượng người gây ra, độ mạnh của cú chạm |
| `energyClass` | `Kinetic`, `Thermal`, `Plasma`, `Electric`, `Explosive`, `Chemical` | Loại năng lượng |
| `radius` | number | 0,5 tới 60 studs |
| `material` | `Metal`, `Flesh`, `Water` | Chất bị chạm |
| `attackType` | string | Tên đòn của máy chủ, thêm `:block`, `:parry` khi bị đỡ |
| `confirmed` | boolean | Như bảng trên |

Ngoài hợp đồng còn `force` (0 tới 3), `name` (tên mẫu), `stop` (điểm cuối của cú quét).

## 20 sự kiện và tên bên Gemini
| Sự kiện | Sinh ra khi | Gemini nhận |
|---|---|---|
| `FootPlant`, `HeavyStomp` | Bàn chân chạm đất, lực dưới hoặc trên 0,92 | `FootPlant`, `HeavyStep` |
| `FootLift` | Bàn chân rời đất | không gửi |
| `PunchImpact`, `ShoulderCollision`, `BodyCollision` | Đấm hoặc vuốt; húc vai khi mất tay; sừng, hàm, ghì | `PunchShockwave` |
| `RocketPunchImpact` | Cú đấm đẩy bằng tên lửa của Atlas | `PunchShockwave` |
| `BladeImpact` | Kiếm Striker, dư chấn lưỡi | `SwordSlash` |
| `PlasmaImpact`, `MissileImpact` | Plasma, đạn rail, axit; tên lửa ngực | `PlasmaBlast` |
| `TailSweep` | Đuôi, có `stop` cách 16 studs | `TailSweep` |
| `GrappleThrow` | Vật qua hông | `BodyRoll` |
| `MechFall`, `KaijuFall` | Thân chạm đất | `LandingImpact` |
| `GroundSlide` | Trượt dài khi đã ngã | `BodySlide` |
| `WallImpact` | Lưng đập nhà, đòn bẫy cọc neo | `WallSlam` |
| `WaterEntry`, `WaterExit` | Chi hoặc thân xuyên mặt nước | cùng tên |
| `ReactorBurst` | Xả lò, sóng điện của Kaiju | `PlasmaBlast` |
| `DetachedPartImpact` | Tay, đuôi, chi đứt rơi xuống | cùng tên |

## Cách nối
```lua
local World = require(script.Parent.CombatWorld)
local off = World.on(function(e) ... end)          -- nghe trực tiếp
local detach = World.attach(WorldCombatAdapter060.new({ mapName = "Shanghai", waterLevel = 1.9 })) -- dịch sang 14 trường của Gemini
```
`attach` đặt `World.owned = true`: nhà cũ của `CitySimulation` thôi nhận đòn từ `MechActor`, tránh vỡ hai lần. Gọi `detach()` khi đổi bản đồ hoặc rời trận.
Người nghe bị lỗi sẽ bị gỡ ra, trận đấu chạy tiếp.

## Đã kiểm và chưa kiểm
- Mô phỏng: `world060` đạt. Đã chạy cùng bộ `WorldCombatAdapter060` thật của Gemini (`f0df43a`): nhận 275 trên 275 sự kiện, không từ chối sự kiện nào.
- Chưa nối trong bản chơi: thế giới 0.6.0 nằm ở nhánh khác. Codex gọi `attach` sau khi gộp và đã đăng ký nhà của bản đồ.
- `JumpLaunch`, `SprintStep`, `BuildingImpact`, `EnergyBeam`, `VehicleContact`, `KaijuRoar` của Gemini chưa có nguồn bên chiến đấu. Xe bị giẫm hiện suy từ `FootPlant`.
