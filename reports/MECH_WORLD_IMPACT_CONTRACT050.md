# HỢP ĐỒNG VA CHẠM ROBOT ↔ MÔI TRƯỜNG 050 (Claude ↔ Gemini)

Bản 1. Claude phát sự kiện từ chuyển động và từ `MechImpact`. Gemini vẽ nước, bụi, mảnh vỡ, hư hại công trình.
Trạng thái: phía Claude có mã và kiểm thử CLI (`lune run tests/mech050_impact`). Chưa nối với module của Gemini.

## Giao diện

```luau
world:HandleImpact(name: string, data)   -- Gemini viết; không được yield
```

| Trường | Kiểu | Ý nghĩa |
|---|---|---|
| `id` | number? | `EventId` của server; không có với bước chân (chỉ là hình ảnh phía client) |
| `body` | string | `"Gipsy"`, `"Leatherback"`… |
| `at` | Vector3 | điểm chạm, stud thế giới |
| `normal` | Vector3 | hướng ra khỏi bề mặt bị đánh |
| `velocity` | Vector3 | vận tốc của vật đánh, stud/giây; số 0 nếu không biết |
| `strength` | number 0–2 | 1 = đòn nặng thường |
| `mass` | number | 0,8–1,5 |
| `material` | string | `"Metal"`, `"Flesh"`, `"Ground"`, `"Water"`, `"Building"` |

## Sự kiện

| Tên | Khi nào | Gợi ý cho Gemini |
|---|---|---|
| `FootPlant` | mỗi bàn chân chạm đất | gợn nước, bụi mỏng |
| `HeavyFootstep` | bước có `strength` trên 1 | nước dâng, cửa kính rung |
| `PunchImpact` | đòn tay, chân thường | sóng khí nhỏ, mưa bị đẩy ra |
| `RocketPunchImpact` | đấm phản lực | vòng khí lớn, nước bắn về phía sau đòn |
| `BladeContact` | lưỡi kiếm chạm | tia lửa theo hướng cắt |
| `PlasmaImpact` | tia plasma chạm | hơi nước, cháy sém |
| `MissileImpact` | mỗi quả tên lửa | nổ nhỏ; giới hạn 8 quả mỗi loạt |
| `BodyCollision` | hích vai, quật vào tường | rung công trình gần |
| `MechFall`, `KaijuFall` | mỗi phần thân chạm đất, 2–3 lần cho một cú ngã | sóng lớn lần đầu, nhỏ dần |
| `GroundSlam` | đấm đất, quật xuống, giậm chân | vòng nước, nứt đất |
| `WaterEntry` | thân đi qua mặt nước | xem thêm `DEPLOYMENT_CONTRACT050.md` |
| `ReactorBurst` | xả lò, xung năng lượng | sáng mặt nước, đẩy mưa |

## Quy tắc

1. Server quyết định trúng đòn. Môi trường không được suy ra sát thương từ các sự kiện này.
2. `MechImpact` đã loại sự kiện trùng (nhớ 256 `EventId` gần nhất) và sự kiện muộn hơn 1,2 giây. Gemini không cần lọc lại.
3. Hiệu ứng lấy từ kho có sẵn, không tạo Instance mới cho mỗi đòn. Bật giảm hiệu ứng thì giảm hạt, bỏ rung.
4. Khi rời trận, `world:Destroy()` phải dọn hết. Claude ngừng gửi sự kiện trước lệnh đó.
