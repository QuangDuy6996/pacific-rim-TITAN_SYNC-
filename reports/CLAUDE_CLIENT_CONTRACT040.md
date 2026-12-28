# Dữ liệu gameplay cho client • Alpha 0.4.0
Nguồn: `Frame` gửi `d.s` (trận), `d.stat` (cá nhân), `d.seat`, `d.dual`, `d.vote`. Không có RemoteEvent, lệnh hay định dạng mới. Không trường nào bị xóa hoặc đổi tên.
Thời gian là giây mô phỏng, so với `s.t`. Khung tới mỗi 0,08 giây nên hãy phát hiện **thay đổi**, đừng chờ đúng bằng. `m = s.mechs[i]`, `e = s.enemy`.

## Đòn của robot (Battle)
| Trường | Kiểu | Ý nghĩa và cách dùng |
|---|---|---|
| m.action | chuỗi | Left, Right, Pin, Pull, Gun, Finish, Burst, hoặc "" khi rảnh |
| m.pending | bool | true: đang vung, chưa chạm |
| m.start / m.commit / m.when | số, start là nil trước đòn đầu | Bắt đầu / hết hủy được / **thời điểm chạm** |
| m.ready | số | Hết hồi thế. Từ when tới ready là đoạn thu đòn |
| m.chain, m.chainAt | 0–3, số | Bước chuỗi và hạn nối. 3 là đòn kết, đẩy gấp đôi |
| m.impact | số | Lần trúng gần nhất. Tăng thì phát tia lửa. s.fx cũng tăng |
| m.echo | bảng hoặc nil | Striker: nhát hai chạm lúc echo.at |
| s.shots[] | mảng | Tên lửa: x, z, tx, tz, start, at (lúc nổ), n (số quả) |
| m.load | 0–3 | Tên lửa Bastion đã nạp |
| m.dash, m.guard, m.parry | số | Còn hiệu lực khi lớn hơn s.t |
| m.reel | số | Khựng khi lớn hơn s.t |
| m.counter | số | Cửa sổ phản công F |
| m.dodgeAt | số | Lần né hoàn hảo gần nhất |
| m.hit | số | Lần nhận sát thương gần nhất, tăng liên tục khi đứng trong axit |

## Robot và lò phản ứng (Battle, Reactor)
| Trường | Kiểu | Ý nghĩa và cách dùng |
|---|---|---|
| m.hp, m.max | số | 0 là gục. Cứu được tới m.revive |
| m.arm / leg / chest | 0–100 | Hỏng tay <30, chân <25 (không lướt), ngực <30 |
| m.energy / heat / sync | 0–100 | Pin, nhiệt, Sync |
| m.mode | chuỗi | Normal, Hot (quá nhiệt), Vent, Critical, Lock. Ba cái cuối hết ở m.untilAt |
| m.od | số | Overdrive còn khi lớn hơn s.t |
| m.window, m.attempt, m.used | số, số hoặc nil, bool | Khẩn cấp mở khi window > s.t. Gửi kèm attempt như hiện tại. Mỗi trận một lần |
| m.stabilizer, m.releasePilot | id hoặc nil | Ai đang giữ G |
| m.ask, m.deadline | chuỗi, số | Drive, Burst hoặc Emergency đang chờ ghế kia |
| d.seat, d.dual | chuỗi, bool | Quyền hiện tại (Left, Right, Solo), hai ghế đều đang lái |

## Quái và boss (Enemy, Boss)
| Trường | Kiểu | Ý nghĩa và cách dùng |
|---|---|---|
| e.state | chuỗi | Chase, Wind (báo đòn), Dive (lặn), Recover, Stun |
| e.attack | chuỗi | Rush, Gore, Acid, Lash, Tail, Slam, Dive, Shock, Crush |
| e.untilAt, e.duration | số | Trong Wind/Dive: **thời điểm đòn chạm** và độ dài báo |
| e.tx, e.tz, e.radius | số | Vùng trúng, cố định từ lúc báo. nil trước đòn đầu (radius, duration) |
| e.unblockable | bool | true: không đỡ được, phải né |
| e.target | số | Máy đang bị nhắm. **Giờ đổi thường xuyên hơn**, nên có vạch chỉ |
| e.skidUntil | số | Trượt đà, cơ hội phản công |
| e.stun, e.air | số | Choáng, bị hất |
| e.poise, e.poiseMax | số | Đầy thì loạng choạng |
| e.plates[1..3] | số | Ngực, chân, đuôi. Từ >0 về ≤0 là vỡ. Tăng trở lại là mọc giáp |
| e.opened | số | Lõi lộ khi lớn hơn s.t. Giờ không bị rút ngắn giữa chừng |
| e.limp, e.tail | số | Què, mất đòn đuôi |
| e.phase | 1–3 | Boss. Tăng thì phát gầm, 1,4 giây (tới e.untilAt). Có thể nhảy từ 1 lên 3 |
| e.exposed, e.struck | bool | Nghiền: lõi lộ, lõi đã trúng. **Chỉ đọc khi state = Wind và attack = Crush** |

## Trận và môi trường (Battle)
| Trường | Kiểu | Ý nghĩa và cách dùng |
|---|---|---|
| s.status, s.tip | chuỗi | Play, Win, Loss và lý do |
| s.wave, s.remaining, s.respawn | số | Đợt, số quái, lúc quái kế xuất hiện (0 khi đang có quái) |
| s.side.now, s.side.ok | số, bool | Mục tiêu phụ |
| s.convoy | bảng hoặc nil | Chỉ nhiệm vụ 1. Bảng trạng thái ở CLAUDE_040.md. **Mới: Pin cũng xảy ra khi Razorback tự húc trụ** |
| s.pins[1..4] | bool | Trụ ở (∓62, −55) rồi (∓62, 55). true → false là vỡ. **Mới: có thể vỡ do quái húc**, không cần người chơi đấm |
| s.voting, d.vote | số, chuỗi hoặc nil | Bỏ phiếu mở khi lớn hơn s.t. Phiếu của mình |
| s.branch, s.rail | chuỗi, bool | "", Pump, Rail. rail: còn đạn |
| s.crisis | số | Sự cố điện ở (80, −85) phải xong trước mốc này. 0 là không có |
| s.blackout | số | Mất điện khi lớn hơn s.t |
| s.flood | bool | Ngập hai rìa (|x| > 70) từ đầu trận. Nhánh Rail cũng ngập từ đợt 4 |
| s.hazard | bảng hoặc nil | Vũng axit x, z, bán kính 23, tới expire |
| s.add | bảng hoặc nil | Viện binh |
| s.breaks | số | Mảng giáp cả đội đã phá, gồm pháo ray. d.stat.breaks là cá nhân |
| s.core, s.leak | số | Lõi cảng 0–100 (không còn âm), giây bị áp sát |

## Cảnh báo sớm suy ra được, không cần trường mới
- Mất điện sau bỏ phiếu: chắc chắn bắt đầu ở `s.voting`, dài 12 giây.
- Axit: khi e.attack = Acid và state = Wind, vũng xuất hiện lúc e.untilAt tại (e.tx, e.tz).
- Thời gian còn lại: `(C.missions[s.mode].limit or C.tune.limit) - s.t`. Mới: Elimination là 660.

## PENDING
- floodWarnAt: chỉ biết nhánh Rail thắng khi hết giờ bỏ phiếu, nên không có mốc báo trước thật.
- Báo trước sự cố điện: phụ thuộc trạng thái quái, chưa có mốc chắc chắn.
- Hướng của cú đánh trúng robot: chưa có. Có thể tính gần đúng từ vị trí quái.
- Trạng thái "Enraged": không tồn tại, dùng e.phase.

## Cho Codex: trường có thể bỏ khỏi khung
Quét src/client của 14bfdd3, e12963f và 11e446e. Các trường dưới không được đọc, chiếm khoảng 3,1 / 6,7 KB ở trận 4 máy. Cần quét lại sau khi gộp.
- s: bonus downs failed fx leak leaks loss nextCrisis remaining respawn rng score seed
- e: ax az blocks evadeAt far habit hx hz immune lastAttack plan planUntil poiseAt repeats retreated shockAt since slip think tired turn
- m: boost brace bufBy bufGuard bufGuardBy bufKey bufUntil by cd chainAt chainKey commit comp countered dasher deadline defender driveWait feints hot lagLeft lagRight low mark missed nextCool nextEnergy parry pending pulse read retry shieldReady shove startHeat threat
Giữ lại những trường Gemini định dùng (pending, commit, parry, chainAt, deadline, respawn, remaining). rng và seed nên bỏ trước tiên vì cho phép đoán đòn kế tiếp.
