# TITAN SYNC 0.6.0 • Chiến đấu, thăng bằng, ghì vật, vũ khí, AI

Nhánh `qa/claude-master060`. Luật nằm ở máy chủ: `src/shared/Impact.luau`, `src/server/Battle.luau`, `src/server/Enemy.luau`, số liệu ở `C.tune.body` và `C.tune.ai` trong `src/shared/Config.luau`. Máy khách chỉ đọc dòng chữ của máy chủ rồi diễn.

## Một cú chạm
`Impact.contact` tạo ra một dòng: ai đánh, ai nhận, đòn, vũ khí, bộ phận, điểm chạm (thế giới và tại chỗ), hướng đẩy, tốc độ, lực, giáp, tư thế, hạng, kết quả. Dòng đó nằm ở `m.blow` và `e.blow`. `Impact.read` đọc lại. Hình ảnh, tiếng, máy ảnh, buồng lái, sổ hư hại và hợp đồng thế giới đều lấy từ đúng dòng này.

## Thăng bằng
`STABLE, UNSTABLE, STAGGER, KNEEL, FALLING, GROUNDED, RECOVERING`. Mỗi cú đẩy cộng vào `m.sway`; đỡ thì chỉ tính 22%, đang đấm, bị đánh sau lưng, gãy gối thì tính nhiều hơn. Vượt ngưỡng thì khụy hoặc ngã.
Chống khóa choáng: ngã xong có 5 giây không ngã lại; dưới đất vẫn đấm, bắn, đỡ được; Lướt để lăn dậy sớm.

## Bộ phận mất được
- Robot: một tay mỗi trận, chỉ khi vỏ còn dưới 55% và tay đó đã nhận từ 14% vỏ, không bao giờ mất khi đang đỡ. Gối gãy thì khụy 3,4 giây rồi đi khập khiễng tới khi sửa bằng H.
- Mất tay thì vai húc thay cú đấm (65%), ghì và kéo bằng một tay (60%), đỡ lọt nhiều hơn một nửa.
- Chân robot không đứt rời. Đây là lựa chọn: đứt chân nghĩa là người chơi hết điều khiển.
- Kaiju: vỏ giáp vỡ trước, rồi đuôi hoặc chi trước đứt. Bộ phận đã mất không còn ra đòn.

## Ghì vật
Kaiju tóm (`Clamp`, `BiteArm`, `TailWrap`) thì máu bị trừ hai phần: 60% ngay, phần còn lại chỉ khi không ai gỡ. Gỡ bằng đấm trái phải luân phiên, bằng pháo dí sát, hoặc đảo thế bằng Q đúng nhịp. Cùng một máy không bị tóm lại trong 17 giây.
Phi công ghì (`F`), kéo quật (`F` lần nữa), 10 kiểu kết liễu chọn theo hoàn cảnh thật: `Plasma, Blade, Heavy, Rocket, Wall, Ground, Ocean, Aerial, OneArm, DualPilot`.

## AI
Chỉ dùng chuyện đã xảy ra, không đọc phím người chơi: che chỗ bị đánh trần (1,6 giây, nghỉ 14 giây), bỏ dở đòn sau hai lần bị parry (không ở độ khó Thường), mất đuôi thì dùng hàm, còn ba chi thì ít húc, rút lui khi yếu.

## Trụ neo
Trụ còn đứng là vật cản: robot và Kaiju đi vòng, ai bị hất vào thì được đẩy ra dần. Trước đây đi xuyên qua.

## Đã kiểm
| Bài | Kết quả | Loại |
|---|---|---|
| `impact060`, `clinch060`, `ai060`, `pylon060` | Đạt | Mô phỏng |
| `mech060_react` 60 phản ứng × 4 robot | Đạt | Mô phỏng chuyển động |
| `mech060_clinch`, `mech060_limbs`, `kaiju060_react` | Đạt | Mô phỏng chuyển động |
| `arena060` 1.296 trận | Đạt | Mô phỏng luật và lớp diễn |
| Bốn robot với Leatherback, hai robot với Otachi | Đã xem trọn các đòn | Studio Play, gọi bằng lệnh QA |

Cân bằng bot: phi công trung bình thắng 335 trên 336 trận (trước 336 trên 336); người mới ở mức Khó khoảng 52% (trước khoảng 57%).

## Chưa thử
Hai người thật trên hai máy khách; kết liễu `DualPilot` với hai người; điện thoại.
