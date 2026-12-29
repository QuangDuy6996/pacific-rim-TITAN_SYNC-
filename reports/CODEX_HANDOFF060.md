# Bàn giao cho Codex • Alpha 0.6.0

Nhánh `qa/claude-master060`, thư mục `TITAN_MASTER060`, nền `51e3d01`. Chưa gộp `master`, chưa đẩy lên mạng, chưa phát hành.
Đọc thêm: `CLAUDE_COMBAT060.md`, `CLAUDE_DAMAGE060.md`, `COMBAT_WORLD_CONTRACT060.md`, `CLAUDE_CINEMATIC060.md`, `CLAUDE_OCEAN060.md`.

## Không đổi
RemoteEvent `Command` và `Frame`, thứ tự tham số, epoch, số thứ tự lệnh, Reactor, hai ghế, kinh tế, DataStore, phần thưởng, thời gian Survival. Không trường cũ nào bị xóa hay đổi tên.

## Luật trận có đổi
Đây là phần cần xem kỹ nhất khi duyệt:
1. Robot có thể khụy và ngã (`C.tune.body`).
2. Kaiju có thể ghì robot; máu của đòn trả hai phần.
3. Robot có thể mất một tay hoặc gãy gối; Kaiju mất đuôi hoặc chi trước.
4. AI dùng chuyện đã xảy ra (`C.tune.ai`), không đọc phím.
5. Trụ neo còn đứng là vật cản.
Bot cân bằng: phi công trung bình thắng 335/336 (trước 336/336); người mới ở mức Khó khoảng 52% (trước khoảng 57%). Chưa có số liệu người thật.

## Trường mới trong snapshot (thêm, không thay)
| Trường | Ý nghĩa |
|---|---|
| `m.blow`, `e.blow` | Một dòng 21 mục cách nhau bằng `;`, đọc bằng `Impact.read`: `id by to kind weapon part class stand armor result force speed x y z lx ly lz px py pz` |
| `m.stand`, `standAt`, `standBy` | Tư thế, lúc bắt đầu, lúc hết |
| `m.sway`, `swayAt`, `steady`, `falls`, `quick`, `wreck` | Độ chao; mốc hết miễn ngã; số lần ngã; đang lăn dậy; máy đã gục |
| `m.lost`, `lostAt`, `knee`, `worn` | Tay đã mất (`ArmL`, `ArmR`), lúc mất, gối gãy (`L`, `R`), mức mòn từng chi |
| `m.catch`, `haul`, `finish`, `freeTill`, `duo` | Đang ghì gì; đang kéo tới; kiểu kết liễu; mốc có thể bị ghì lại; đòn của cả hai ghế |
| `e.fell`, `lost`, `lostAt`, `worn` | Lúc ngã, phần đã đứt |
| `e.grip`, `grabs`, `fled` | Dòng ghì (`Impact.readHold`), số lần ghì, đã rút lui |
| `e.cover`, `coverAt`, `coverUntil`, `bareHits`, `barePart`, `parried`, `feintAt` | Trạng thái AI thích nghi |
| `s.blows`, `cuts`, `holds`, `freed`, `grip` | Bộ đếm của trận và lần ghì đang diễn ra |
| `BattleDamageSnapshot.LostLimb` | Tay đã mất; việc sửa có thêm `Work = "Limb"` |

Thuộc tính mới: `Fluid` (0 tới 1) trên `Player` để giảm hoặc tắt dịch Kaiju; `Act` trên thân công nhân.

## Nối thế giới của Gemini
```lua
local detach = require(script.Parent.CombatWorld).attach(WorldCombatAdapter060.new({ mapName = "Shanghai", waterLevel = 1.9 }))
```
Gọi sau khi nhà của bản đồ đã đăng ký; gọi `detach()` khi đổi bản đồ. Đã thử cùng bộ thật của Gemini ở `f0df43a` trong mô phỏng: nhận 275/275.
Hai điều cần giữ khi gộp: tên thư mục bản đồ bắt đầu bằng `World_` (máy ảnh tránh tường dựa vào đó), và vòng báo nguy hiểm ở Hạ Long nằm trên đỉnh sóng (đã nâng trong `WorldHaLong.luau`).

## Va chạm nhà
Máy chủ vẫn chưa chặn robot đi vào nhà (từ 0.5.0). Ở mép sân Cảng Đêm robot lùi được vào trong nhà kho; máy khách làm mờ nhà để người chơi còn nhìn thấy. Nếu Codex thêm va chạm nhà ở máy chủ thì phần làm mờ tự không dùng tới.

## Lệnh QA
Chỉ chạy khi `RunService:IsStudio()` và có `workspace.WorldQA`. Đặt chữ vào thuộc tính `Order` của `workspace.WorldQA`:
`0 Place`, `30 Alone`, `Slam 90 2 Strike`, `0 Ripe`, `2 Foe`, `1 Low`, `0 Win`, `0 Lose`, `ArmL Lost`, `KneeR Lost`, `Tail Cut`, `Reactor Hurt`, `Gore Grab`, `Turn Act`, `Left Act`, `Finish Act`, `Air End`, `Ground End`, `Ocean End`, `Two End`.
Nên gỡ `trial()` khỏi `Host.server.luau` khi đóng gói phát hành.

## Bài thử có sửa, cần xem lại
- `mech060_clinch` (mới trong đợt này): nới giới hạn tốc độ tay lúc ghì (300 studs/s) và lúc thả đuôi (420), bỏ trường hợp Otachi bị tóm vuốt vì đuôi nằm chỗ khác.
- `claude_combat040`: hình nộm được giữ ngủ trong vòng đo sát thương, vì AI mới chủ động che.
- `finale050`: chỉ đòi có hình các bộ phận.
- `cockpit060` (mới): vùng 13° nhìn thẳng phải trống; riêng phần gắn trên tay phi công được chạm mép tới 6,5° khi đang ra đòn. Mức này đã **nới** từ 8° trong lúc làm, vì cú đấm của phi công thật đi qua mép.
- Bot trong `bots.luau` biết gỡ khi bị ghì.
- Các bài cũ khác chỉ đổi dòng nạp mô-đun vì `Battle` nhận thêm `Impact`.

## Quyền tài sản: chặn phát hành
Lưới Gipsy, Striker, Atlas, Hunter, Leatherback, Otachi lấy từ gói mẫu Pacific Rim mà chủ dự án chọn để thử cục bộ. **Quyền phát hành chưa được xác minh.** Tệp nằm ở `assets_local/` và `build/TitanSync_Play060.rbxlx`, đều bị Git bỏ qua. `build/TitanSync.rbxlx` không chứa chúng và dùng thân khối. Phi công, công nhân, hangar và các mặt cắt do dự án tự dựng; mặt cắt tay, đuôi dựa trên lưới của gói nên chịu cùng giới hạn.
Bản Play dựng lưới bằng `EditableMesh` trên máy người chơi, hạn mức khoảng 80 MB: với Striker, Atlas hoặc Hunter thì Kaiju rơi về LOD2.

## Nhờ Codex
1. Chạy Dual hai máy khách trong Studio: giữ G, mất kết nối, kết liễu `DualPilot`, cùng bỏ qua phim.
2. Quyết định có nhận luật ngã, ghì, mất tay vào nhánh chung hay không.
3. Gộp thế giới của Gemini rồi gọi `attach`.
4. Thử điện thoại và đo bộ nhớ.
