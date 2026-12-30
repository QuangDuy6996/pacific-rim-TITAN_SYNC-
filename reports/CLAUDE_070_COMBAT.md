# CLAUDE 070 • Vật lộn hai chiều và va chạm thành phố

Phần 10 và 11 của chỉ thị 0.7.0. Máy chủ quyết định mọi thứ; client chỉ vẽ lại.

## Điều khiển

Q hoặc nút Khóa để ôm, rồi F để quật. Hướng lấy từ phím đi **đúng lúc bấm F** (0,8 giây trước khi thả tay), nên cả hai người chơi đều thấy trước thân máy chuẩn bị thế nào.

| Phím đang giữ | Thế | Kết quả |
| --- | --- | --- |
| Ngang | `Throw` quật hông | Kaiju bay 12 đến 31 stud, nằm 1,5 giây |
| Lùi | `Over` quật qua vai | bay qua đầu robot, lâu hơn 45% |
| Tới | `Ram` húc vai | hai thân dính nhau 0,6 giây, dồn vào tường |
| Không giữ | tự chọn trụ neo hoặc nhà gần nhất, không có thì quật ngang | |

Lực nhấc = khối lượng robot × tay còn lại × thế trụ × đầu gối × pin × nhiệt, chia cho khối lượng Kaiju (`Impact.lift`). Dưới 0,62 chỉ đẩy lùi (`Shove`), dưới 0,36 cả hai cùng ngã (`Topple`). Tay yếu giữ được ít giây hơn, hết giờ Kaiju giằng ra và có thể ôm ngược lại.

Chiều ngược lại: Kaiju ôm robot (Clamp, BiteArm, TailWrap như 0.6.0), hết giờ thì ném robot. Nó ưu tiên hướng có nhà hoặc trụ gần đó nhưng không ném ra sau lưng mình. Đấm luân phiên để thoát, đỡ đúng lúc để lật thế.

## Va chạm

`src/shared/Blocks.luau`, Luau thuần, máy chủ và client dùng chung. Mỗi nhà là một hộp, mỗi thân là một hình tròn.

- Quét cả đoạn đường giữa hai bước, lấy điểm chạm đầu tiên, kể cả góc nhà. Không thân nào nhảy xuyên tường.
- Công va chạm = khối lượng × (vận tốc theo pháp tuyến ÷ 60)². Dưới 0,12 là chạm nhẹ, không để lại gì.
- Mỗi mặt nhà chia thành ô (`W1`, `W2`…). Ô nứt, rồi vỡ thành hốc rộng bằng thân. Thân mất ít nhất 25% tốc độ khi xuyên qua. Phần tường còn lại vẫn chặn.
- Nhà chỉ sập khi đã mở từ hai hốc hoặc bị đánh sâu thêm, và tổng công đủ lớn. Nhà kính trong bài kiểm sập sau 6 lần quật cùng một chỗ.
- Mỗi cú ném chỉ trừ máu do tường một lần. Tường không bao giờ giết phi công.
- Kaiju lao vào nhà thì dừng ở đó. Kaiju đi tìm robot biết vòng qua nhà.
- Đạn và cú đấm vẫn bỏ qua nhà, chưa làm.

## Hợp đồng dữ liệu 0.7.0 (cho Codex và Gemini)

Ba trường mới trong gói trạng thái, chỉ thêm, không đổi trường cũ:

| Trường | Ý nghĩa |
| --- | --- |
| `s.city` | Nhà không còn nguyên: `NY_Block_NE:2:W1/1,W2/2/-6.4/11.5/14.5\|…` = mã nhà : trạng thái 0–4 : ô/bậc/tâm/nửa rộng/sâu. Đọc bằng `Blocks.read`. |
| `s.clash` | Tối đa 8 dòng sự kiện của 2,5 giây gần nhất, mỗi dòng có số riêng tăng dần. Đọc bằng `Blocks.heard`. |
| `m.toss`, `m.tossX`, `m.tossZ` | Cú quật đang chuẩn bị và hướng của nó. |

Mỗi dòng `s.clash`: `n;t;type;who;by;x;z;nx;nz;vx;vz;work;air;house;bay;state`. `who` và `by` là `E` (Kaiju) hoặc `M1`, `M2`. Loại: GrappleStart, GrappleLock, GrappleRelease, GrappleThrow, BodyCollision, WallImpact, FacadeBreach, StructuralImpact, GroundSlide, MechFall, KaijuFall, WaterEntry.

`src/client/Clash.luau` đọc từng số đúng một lần rồi gọi `CombatWorld.tell` với `eventId = c<trận>:<số>`, giống nhau trên mọi máy. Người vào sau, xem lại và tái đấu: số cũ không được kể lần hai; thành phố dựng theo `s.city`.

**`Pull` không còn là `GrappleThrow`.** Nó thành `GrappleStart`, không gây hỏng gì. Cú ném thật do máy chủ kể riêng.

### Nối thế giới của Gemini

`CombatWorld.attach` chưa được gọi ở đâu trong nhánh này, vì `WorldCombatAdapter070` nằm ở nhánh Gemini. Khi Codex ghép hai nhánh:

```lua
local off = CombatWorld.attach(WorldCombatAdapter070.new({ mapName = "NewYork" })) -- gọi off() khi rời bản đồ
```

- `attach` nhận cả adapter 060 lẫn 070. Từ lúc đó `CityLife` không động vào nhà nữa.
- 15 trường theo `WORLD_COMBAT_CONTRACT070`. `GrappleThrow` gửi với `confirmed = false` để cú ném vừa bắt đầu không làm vỡ nhà.
- `buildingId` và `zoneId` là mã nhà và ô mặt tiền của `Blocks`. Muốn máy chủ dùng nhà của Gemini: `Blocks.from(CityArenaContract070.get(map).buildings)` đổi sang hàng của `Blocks.maps`.
- Đã thử `clashcity070` với adapter thật của Gemini (chỉ đọc): 1.738/1.738.

## Hình

`ThrowMoves.luau` (thế mới): OverThrow, RamDrive, ShoveOff, LiftFail; phía Kaiju KLifted, KHurlSide, KHurlOver, KDriven. HipThrow có sẵn. Hai tay ôm thân Kaiju bằng IK (`Clinch` kiểu `Hug`) tới lúc thả. Kiểu ngã chọn theo hướng bay so với thân và chạm đất đúng lúc máy chủ báo.

`CityLife`: mặt tiền vỡ là lỗ thật. Khối tường bị cắt quanh hốc, bên trong có sàn gãy, thép cong, đống gạch. Đòn chỉ nhìn thấy ở client không còn làm hỏng nhà của máy chủ.


## Hư hại thân máy (phần 12)

Đã có từ 0.6.0 và giữ nguyên: 24 bộ phận có mức riêng, vết lõm cháy ở điểm đo thật trên giáp, tấm giáp lỏng rồi rơi, dây hở, khói, tia lửa, dầu, đèn và lò chập chờn, mất tay, gãy gối, đi khập khiễng, bụi, nước, a xít. Kaiju có giáp nứt, vết cắt, vết cháy, chất phát sáng chảy theo nhịp, đứt đuôi hoặc chi và mất đòn đi kèm.

Mới thêm:

| Hư hại | Hình |
| --- | --- |
| Kính che | Vết nứt hình sao, 1 đến 3 vết theo mức hỏng |
| Gối hoặc bắp tay ở mức nguy kịch | Piston gãy, thanh và ống lủng lẳng từ điểm gắn, đung đưa theo bước |
| Cẳng tay hoặc bàn tay hỏng hẳn | Bàn tay rũ xuống, lắc theo thân |
| Vũ khí ở mức nguy kịch | Sau khi bắn, nòng kẹt rồi mới đóng (`WeaponJam`) |
| Nhiệt trên 80% | Bộ làm mát xì hơi, càng nóng càng dày |
| Kaiju vỡ giáp chân (`e.limp`) | Kéo lê một chân. Trước đây máy chủ có tính chậm lại nhưng hình không đổi |

Vết thương gắn vào khớp nên xoay theo thân. Chưa làm: gãy sừng, vì mẫu không có sừng tách rời.

## Quái và trùm (phần 13)

Quái chỉ dùng thứ ai cũng nhìn thấy: khoảng cách, chi hỏng, nước, nhà. Không đọc phím bấm.

- **Khoảng cách:** xa thì lao tới, gần thì cào hoặc giáng. Đứng giữa hai robot thì quét đuôi.
- **Chỗ yếu của robot:** đi vòng sang bên mất tay hoặc gãy gối, đổi ý tối đa hai giây một lần. Robot gãy gối bị nhắm nhiều hơn.
- **Nước ngập:** Razorback chậm còn 75% và ít lao. Hai loài biển nhanh hơn 10%.
- **Nhà sập gần 36 stud:** nhảy tránh và mất 0,6 giây. Đòn đang ra không bị hủy.
- **Trùm:** mỗi pha lộ một chỗ khác nhau trong 3 giây sau đòn lớn: đuôi, rồi chân, rồi lõi. Chỗ đó sáng, chảy chất phát quang, có dòng báo trên HUD.
- Đã có từ trước: né sau khi nhìn thấy đòn, che chỗ bị đánh nhiều, đánh nhử, rút lui, đi vòng nhà, ôm và ném robot vào nhà.

Trường mới từ máy chủ: `e.tender` (0, 2 chân, 3 đuôi) và `e.tenderUntil` (giờ trận). Client cũ bỏ qua vẫn chạy đúng.

Ba lỗi cũ tìm được khi đo:

1. Quái đứng yên khi robot tựa sát tường bên kia nhà, vì quái to hơn không có chỗ đứng ở điểm đó.
2. Trùm bị kẹt giữa trụ neo và nhà ở New York.
3. Robot bị đẩy vào trong nhà ở mép bản đồ, vì mặt tường gần nhất nằm ngoài đấu trường.

Cân bằng bằng phi công máy, 48 trận mỗi mức, cũ → mới: người mới thắng 43 → 42, trung bình 1.013 → 1.003 giây; quen tay 48 → 48, 731 → 721; giỏi 48 → 48, 487 → 482. Trùm gần như không đổi.

Bài kiểm: `tests/ai070.luau` (360 lần tìm đường qua ba thành phố), `tests/wound070.luau`. **Chưa xem trong Studio.**
