# HỢP ĐỒNG TRIỂN KHAI TRÊN BIỂN 050 (Claude ↔ Gemini)

Bản 1. Claude giữ timeline, robot, camera, điểm móc. Gemini giữ trực thăng, cáp, biển, thời tiết, nước bám.
Trạng thái: phía Claude đã có `src/client/Deployment.luau`, chạy được cả khi không có module môi trường. Kiểm thử: `lune run tests/mech050_drop` (mô phỏng, không phải Studio).

## Quy ước chung

- Đơn vị stud, trục Roblox, yaw 0 nhìn về −Z, phải là +X. Robot cao 27 stud (tỷ lệ `27 / 79,299` so với file nguồn).
- Mọi thứ chỉ là trình diễn phía client. Server vẫn quyết định lúc nào vào trận. Không thêm Remote.
- Chỉ timeline của Claude phát sự kiện. Module môi trường không tự hẹn giờ nối tiếp giai đoạn; nó chỉ phản ứng.
- `time` luôn là giây kể từ `TransportStart` theo đồng hồ timeline (có thể dừng, chạy chậm). Đừng dùng `os.clock`.

## Giao diện module môi trường

```luau
local env = DeploymentEnvironment.new()          -- Gemini viết
env:Initialize(context)                          -- được phép yield để dựng; trả về khi sẵn sàng
env:Start()
env:Update(dt, context)                          -- gọi mỗi frame, dt đã nhân tốc độ timeline (0 khi dừng)
env:HandleEvent(name, data)
env:Skip()                                       -- về ngay trạng thái sau Cleanup, không để lại hiệu ứng
env:Reset()                                      -- chạy lại được từ đầu
env:Destroy()                                    -- không còn Instance hay Connection nào
```

`context`:

| Trường | Kiểu | Ý nghĩa |
|---|---|---|
| `map` | `"Shanghai" \| "NewYork" \| "HaLong"` | bản đồ |
| `quality` | `"Cinema" \| "Balanced" \| "Lite"` | mức đồ họa |
| `reduceFx` | boolean | giảm rung, giảm hạt |
| `waterY` | number | cao độ mặt nước tại điểm thả |
| `robots` | mảng, 1 (Solo) hoặc 2 (Dual) phần tử | xem dưới |
| `camera` | CFrame | camera của frame hiện tại, để chọn LOD và âm lượng |

Mỗi `robots[i]`:

| Trường | Ý nghĩa |
|---|---|
| `id`, `model` | số ghế; `"Gipsy"`, `"Striker"`, `"Atlas"`, `"Hunter"` |
| `root` | CFrame dưới chân robot |
| `velocity` | Vector3, stud/giây |
| `lift` | mảng 4 CFrame thế giới: điểm móc cáp (bảng dưới), cập nhật mỗi frame |
| `feet` | mảng 2 Vector3: tâm bàn chân trái, phải |
| `drip` | `{ [tên]: CFrame }`: `Shoulder_L/R`, `Forearm_L/R`, `Head`, `Torso`, `Shin_L/R` để gắn nước chảy |
| `mass` | 0,8–1,35; dùng để chỉnh cường độ nước |

## RobotAttachment

Bốn điểm, thứ tự cố định: trước-trái, trước-phải, sau-trái, sau-phải. Tính theo xương `Torso` nên chạy theo thân khi robot đung đưa.
Vị trí so với khớp `Torso` ở dáng nghỉ (stud, Gipsy): `(∓3,4; 5,2; −0,9)` và `(∓3,4; 5,2; 2,6)`. Robot khác lấy giá trị trong `context`, đừng chép số này.
`RightVector`, `UpVector` của CFrame là mặt vai; cáp phải đi ra trong nửa không gian `UpVector`.

## Sự kiện, thứ tự và mốc mặc định

Thời điểm dưới đây là mặc định cho bản 14 giây, suy từ 0–11,5 giây đầu của video tham chiếu. Timeline có thể co giãn: luôn dựa vào sự kiện, không dựa vào số giây.

| Sự kiện | Mặc định (s) | `data` | Bên Claude làm | Bên Gemini làm |
|---|---|---|---|---|
| `TransportStart` | 0,0 | `{ time, path = {Vector3} }` | robot treo, chân buông, camera nhìn từ trên xuống | đội hình bay theo `path`, cáp căng |
| `Approach` | 2,0 | `{ time, dropAt = Vector3, eta }` | camera ngang ngực, rồi ngang mặt biển | giảm tốc, rotor wash khi thấp |
| `PrepareRelease` | 5,6 | `{ time, eta }` | đầu cúi, gối co nhẹ, đèn ngực sáng | cáp căng tối đa, bay đứng |
| `Release` | 6,4 | `{ time, robot }` | robot rơi (`g` = 60 stud/s²), tay mở ra | mở móc, thu cáp, trực thăng nảy lên |
| `WaterEntry` | 7,1 | `{ time, robot, at, speed, feet, size, strength }` | chân vào nước | nước phụt, vòng sóng, sương |
| `GroundContact` | 7,25 | `{ time, robot, at, strength }` | chân chạm đáy, camera rung | đục nước, sóng thứ hai |
| `Compression` | 7,3 | `{ time, robot }` | gối nén, thân gập, tay chống đà | nước đổ khỏi vai |
| `Recovery` | 8,2 | `{ time, robot }` | đứng dậy | nước chảy thành tấm rồi thành giọt |
| `Activation` | 9,6 | `{ time, robot }` | cận mặt, kính và lò phản ứng sáng | mưa nhẹ trên kính, trực thăng tách ra |
| `FirstStep` | 11,4 | `{ time, robot, foot, at }` | bước đầu tiên về phía trận | sóng quanh chân |
| `GameplayStart` | 13,6 | `{ time }` | camera, HUD và phím trả cho người chơi | tắt dần trong ≤ 1,5 s |
| `Cleanup` | 15,0 | `{ time }` | xóa phần trình diễn | thu hồi mọi thứ |

`strength` nằm trong 0–1: `clamp(speed / 48, 0, 1) × mass` rồi chặn ở 1.

## Skip, Cancel, mất kết nối

- `Skip` có thể đến ở bất kỳ lúc nào, kể cả trước `TransportStart` và giữa lúc rơi. Sau `Skip` sẽ **không** có sự kiện nào khác ngoài `Cleanup`.
- Dual: mỗi máy bỏ qua riêng. Cảnh chỉ ở client nên không làm người kia mất cảnh. Trận bắt đầu theo giờ server.
- `Cancel` = trận bị hủy hoặc người chơi rời đi: giống `Skip` nhưng không trả camera về trận.
- Người thứ hai mất kết nối giữa cảnh: `robots[2]` biến mất khỏi `context` ở frame kế tiếp; trực thăng của robot đó thả cáp và bay đi.
- Vào lại giữa cảnh: không phát lại, vào thẳng trận.

## Ranh giới

- Gemini không đổi model, rig hay camera. Claude không đổi biển, trời, trực thăng.
- Thời gian giữ: nếu `Initialize` lâu hơn 4 giây, timeline chạy không có môi trường thay vì bắt người chơi chờ.
- Sau sự kiện `Cleanup` timeline gọi `Destroy()` đúng một lần. Sau `Skip` cũng vậy.
- Từ `GameplayStart` đến `Cleanup` người chơi đã lái robot: `context.robots[i].root` khi đó là vị trí thật trong trận.
- Dual: robot thứ hai rơi trễ 0,55 giây; mọi sự kiện có `robot` đến riêng cho từng robot, còn `GameplayStart` và `Cleanup` chỉ đến một lần, theo robot rơi sau.
- Nếu `HandleEvent` hay `Update` báo lỗi, timeline ngắt module đó, ghi một `warn` và chạy tiếp.
