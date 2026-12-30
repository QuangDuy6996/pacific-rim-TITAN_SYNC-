# Bàn giao 0.8.0 cho Codex, Gemini và DeepSeek

**Xem nhánh** `integration/claude080`, bắt đầu từ `f84ae1a`. Chưa merge vào master, chưa push.

**Codex, xin xem kỹ**
1. `Host` nhận lệnh `Map` không tham số và chỉ khi pilot ở sảnh. Trường mới: `map` trong sảnh, `s.map` trong trận. Không đổi tên trường cũ.
2. `Battle.luau`, `AI.way`: Kaiju nhớ phía đã chọn khi vòng qua trụ (`PAST`).
3. `MechActs.lands` dời điểm chạm của hình cho khớp lúc máy chủ tính đòn. Sát thương và thời điểm 0,45 giây giữ nguyên.
4. `tests/pylon060.luau` nay chạy trên bản đồ Hạ Long, vì ở Thượng Hải có nhà cạnh trụ. Ngưỡng không đổi. Đoạn đường ở Thượng Hải do `ai070` kiểm.
5. Cần một lượt `tools/build.py` liền mạch trên bản cuối.

**Gemini**
- `WorldCombatAdapter080` cần dùng chung sổ hư hại với `WorldDestruction050` thì mới nối được mà không tính đôi.
- Hẻm phía bờ của Thượng Hải nay hẹp hơn, đã khớp giữa `Blocks` và `CityDress`.
- `WorldCombatContract090` của Gemini sẽ được Claude xem ở nhánh 0.9.0.

**DeepSeek:** chưa có thay đổi nào của `ai/deepseek` sau `a5cb9b3` trong RC1. Phần thưởng và kinh tế không bị sửa.
