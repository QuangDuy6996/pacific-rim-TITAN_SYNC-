# HỢP ĐỒNG BẢO DƯỠNG VÀ KHỞI ĐỘNG 050 (Claude ↔ Gemini)

Bản 1. Claude giữ timeline, robot, tấm giáp, lò phản ứng, camera. Gemini giữ nhà chứa, công nhân, cần cẩu, bệ đỡ, cáp nguồn, tia lửa, khói, ánh sáng nhà chứa.
Module phía Claude: `src/client/MechMaintenance.luau`. Đơn vị, trục, `context`, quy tắc báo lỗi và 7 hàm `Initialize … Destroy` giống hệt `DEPLOYMENT_CONTRACT050.md`; module của Gemini nên tên `HangarEnvironment.luau`.

## Marker trên robot

`context.sockets[tên]` là CFrame thế giới, cập nhật mỗi frame vì robot có cử động. `LookVector` hướng ra ngoài thân; thiết bị tiến vào theo `-LookVector`.
Tọa độ dưới đây là của Gipsy đứng nghỉ, gốc giữa hai bàn chân, mặt nhìn −Z, đơn vị stud. Dùng để dựng nhà chứa trước. Ba robot kia đọc từ `context`.

| Marker | X, Y, Z | Hướng ra | Ghi chú |
|---|---|---|---|
| `RepairHead` | 0; 24,6; −2,2 | trước | mặt nạ, kính |
| `RepairChest` | 0; 20,5; −3,4 | trước | khoang lò phản ứng |
| `RepairArmL`, `RepairArmR` | ∓6,6; 17,1; 1,0 | ra hai bên | cẳng tay, ba tấm mở bản lề |
| `RepairLegL`, `RepairLegR` | ∓3,2; 6,5; −1,8 | trước | ống chân |
| `ReactorSocket` | 0; 20,5; −1,3 | trước | tâm turbine |
| `PowerSocket` | 0; 19,6; 3,6 | sau | cắm nguồn ngoài |
| `CoolingSocket` | 0; 17,4; 3,2 | sau | ống làm mát |
| `ShoulderHookL`, `ShoulderHookR` | ∓4,6; 25,3; 1,2 | lên | móc giữ vai, dùng chung với cáp trực thăng |
| `MaintenancePlatform` | 0; 0; 0 | trước | mặt bệ, bằng lòng bàn chân |
| `WeaponSocket` | 6,2; 16,0; 0,5 | ra phải | kiếm, súng ở cẳng tay phải |

Bao ngoài khi robot thao tác: rộng 24 (tay dang khi thử), cao 28, sâu 14. Sàn công tác nên cách thân ít nhất 2,5 stud và phải rút hết trước `ReleasePlatform`.

## Tấm giáp tháo được

Claude di chuyển tấm giáp. Cần cẩu của Gemini bám theo `context.panels[tên].hook` (CFrame) khi `held == true`.

| Tấm | Gipsy | Cách mở |
|---|---|---|
| `ChestArmor` (vỏ trước) | có | tháo hẳn, lui thẳng ra trước 3,8 stud rồi mới lên |
| `ChestCollar` (cổ giáp) | có | tháo hẳn, nhấc thẳng lên 3,4 stud rồi mới sang ngang |
| `ChestBack` (giáp lưng) | có | tháo hẳn, lui thẳng ra sau 3,4 stud rồi mới lên |
| `Plate_L`, `Plate_R` | có | tháo hẳn, nhấc lên và ra ngoài |
| `Chest_L`, `Chest_R` | có | bản lề, bốn piston mỗi bên co giãn theo |
| `PanelA/B/C` × `_L/_R` | có | ba tấm cẳng tay mở bản lề |
| Đùi, gối, ống chân, đầu | **không** | trong file gốc là một khối liền, bên trong không có cơ khí; chỉ có đèn soi và tia hàn bên ngoài |

Striker, Atlas, Hunter: chỉ mở được phần nào có mesh rời thật. Danh sách nằm trong `context.panels`; đừng giả định tấm nào cũng có.

## Sự kiện

`HandleEvent(name, data)`, `data.time` là giây trong clip, `data.clip` là tên clip.

| Sự kiện | `data` thêm | Bên Gemini |
|---|---|---|
| `MaintenanceStart` | `parts` = danh sách marker sẽ dùng | bật đèn, công nhân vào vị trí |
| `InspectionStart` | `socket` | xe nâng, đèn soi tới marker |
| `RepairStart` | `socket`, `seconds` | tia hàn, khói trong `seconds` giây |
| `ArmorReleased` | `panel` | cẩu kẹp tấm |
| `ArmorAttached` | `panel` | tấm đã vào khớp, cẩu nhả |
| `ArmorLocked` | `panel`, `index`, `count` | tiếng chốt, tia lửa nhỏ |
| `PowerConnected` | | cáp nguồn sáng, đèn phụ |
| `ReactorStarting` | `seconds` = 4,5 | đèn nhà chứa sụt nhẹ |
| `ReactorStable` | | đèn trở lại |
| `PilotConnected` | | |
| `RobotOnline` | | công nhân lùi, còi |
| `ReleasePlatform` | | mở kẹp vai, rút sàn, tháo cáp |
| `DeploymentReady` | | mở cửa nhà chứa |
| `MaintenanceEnd` | | |
| `Skip` | | về ngay trạng thái cuối, không hiệu ứng treo lại |
| `Cleanup` | | thu hồi mọi thứ |

Sau `Skip` chỉ còn `Cleanup`. Sự kiện trong một clip luôn đến đúng một lần, đúng thứ tự, kể cả khi frame bị giật.

## Clip

| Clip | Giây | Dùng khi |
|---|---|---|
| `FirstStartup` | 18,5 | lần đầu |
| `QuickDeployment` | 6,5 | các trận sau |
| `PostBattleRepair` | 12 | hư hại vừa |
| `HeavyRepair` | 20 | hư hại nặng |
| `WeaponInstallation` | 8 | đổi trang bị |
| `FullDeployment` | ~32 | nhà chứa + trực thăng + thả xuống biển (nối `DEPLOYMENT_CONTRACT050.md`) |

`context.reactor` (0–1) và `context.heat` (0–1) cập nhật mỗi frame để đèn nhà chứa phản ứng theo robot.
Dữ liệu hư hại chỉ để hiển thị. Không module nào ở đây ghi vào gameplay.
