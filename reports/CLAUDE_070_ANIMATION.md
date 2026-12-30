# CLAUDE 070 • Bước đi nặng và đòn đánh theo tình huống

Phần 8 và 9 của chỉ thị 0.7.0. **Chưa thử trong Studio.** Mọi số dưới đây đo bằng mô phỏng và ảnh Blender.

## Trường mới cho Codex và Gemini

`m.form` (chuỗi, máy chủ ghi lúc bắt đầu đòn trái hoặc phải): tên thế đánh, hoặc `""` là chuỗi đòn riêng của robot. Chỉ dùng để vẽ. Sát thương, tầm và thời điểm trúng không đổi. Client cũ bỏ qua trường này vẫn chạy đúng.

Khi thế đánh là gối hoặc đá và phi công nhắm thân trên, bộ phận trúng trong `e.blow` là `Chest`, vì chân không tới đầu.

## Đòn đánh theo tình huống

Máy chủ chọn trong `Impact.form` theo thế đứng thật. Cột ghi tay trái / tay phải.

| Tình huống | Gipsy | Striker | Atlas | Hunter |
| --- | --- | --- | --- | --- |
| Quái đang nằm | giẫm / đấm xuống đất | giẫm / chém bổ | giẫm / đấm xuống đất | giẫm |
| Vừa đỡ hoặc né đúng lúc | phản đòn | đâm | đẩy hai tay | phản đòn |
| Vừa lướt tới | húc vai | húc vai | húc cả thân | húc vai |
| Đang lao tới | đấm chạy | đâm / đấm chạy | húc vai | đá trước |
| Quái ở bên hông | trái tay / đá ngang | chém ngang / đá ngang | trái tay | đá ngang |
| Áp sát dưới 19 stud | chỏ / gối | gối / chỏ | đẩy hai tay / gối | gối / chỏ |

- Đòn thứ ba của chuỗi luôn là đòn riêng của robot, trừ khi quái đang nằm.
- Không đá khi chân dưới 40, gối gãy, đang loạng choạng, quái xa hơn 31 stud hoặc là trùm. Mất tay thì vai đánh thay.
- Đỡ trúng lúc: cẳng tay gạt đòn sang bên (Striker gạt bằng kiếm). Né hoàn hảo: thân nghiêng khỏi đường đòn. Trước đây cả hai không có động tác riêng.
- Mới dựng: `SideKick`, `Push`. Các đòn thẳng, móc, từ dưới lên, bổ, quật, húc, đỡ hai tay đã có từ 0.6.0 và giữ nguyên.

## Đòn chạm đúng thân đối thủ

Trước đây nắm đấm dừng cách thân quái 5 đến 9 stud khi đứng xa 25 đến 28 stud: chỗ nhắm (`loco.target`) có sẵn nhưng không ai gán.

`src/client/BlowReach.luau` tìm điểm gần nhất trên thân quái đang được vẽ. Robot bước tới tối đa 10 đến 20 stud trong lúc lấy đà (4 stud nếu chân hỏng), tay hoặc chân đi đúng tới điểm đó, rồi lùi về. Quái nằm lệch bên thì bước ngang tối đa 7 stud và giẫm từ trên xuống. Chỉ hình vẽ di chuyển, vị trí trên máy chủ giữ nguyên.

## Bước đi nặng

- **Trượt chân:** phanh gấp hoặc bị đánh mạnh thì bàn chân đang tì cày trên mặt đất, có bụi, tia lửa và tiếng.
- **Cản nước:** nước càng sâu, bước càng chậm, nhấc chân thấp, thân đổ tới, tay giơ cao, chạm đáy nhẹ. Tốc độ trên máy chủ không đổi.
- Tám pha bước, khóa chân, bám địa hình, trễ vai, piston, rung giáp, xoay theo bước và đi khập khiễng đã có từ trước.

## Lỗi cũ tìm được khi đo

1. Chân đang nhấc giật tới 6 stud khi robot đổi giữa đi và đứng.
2. Hông rơi 8 stud trong một khung hình khi nhấc bàn chân sau đang nhón gót.
3. Cú giẫm đi xuyên thân quái đang nằm. Nay bàn chân dừng trên phần thân nó gặp.

## Kiểm thử

| Bài | Đo gì |
| --- | --- |
| `tests/blow070` | Bốn robot, mọi thế, nhiều khoảng cách: điểm chạm, tốc độ khớp, không giật. Phần `server`: chọn thế, sát thương và thời gian không đổi |
| `tests/heavy070` | Trượt chân, đi trong nước |
| `tests/actor070` | Toàn bộ diễn viên thật (giáp, vết thương, nước) trên máy chủ thật: hình và máy chủ cùng tên đòn, khoảng hở lúc trúng |

Trong `actor070` khoảng hở lúc trúng lớn nhất là 3,8 stud (húc vai, Striker), phần lớn dưới 1 stud.

## Chưa làm

- Chưa xem bằng camera thật, nhất là bước tới 20 stud.
- Đòn vẫn bỏ qua nhà đứng giữa hai thân.
- `MechCombo.luau` không được client nào dùng, giữ nguyên.
