# CLAUDE 090 • Bàn giao cho Codex và Gemini

Nhánh `feature/claude-gameplay090`, worktree `TITAN_CLAUDE090`, tách từ RC1 `1cc98b9`. Chưa gộp, chưa đẩy lên mạng, chưa tải tài sản nào.

Bản để thử: `build/TitanSync_Claude090_QA.rbxlx`. Bản này chứa model Pacific Rim, **chỉ thử trên máy này**, không nằm trong Git. Kết quả kiểm thử: `CLAUDE_QA090.md`.

## Giao diện đã đổi
| Chỗ | Thay đổi | Ai cần biết |
|---|---|---|
| `Config.ai.punishRest = 8` | Số giây giữa hai lần Kaiju phạt cú đấm hụt | Codex |
| `Config.tune.survive = 330` | Trước là số viết cứng trong `Battle`. Giá trị không đổi | Codex |
| `CombatWorld.payload090` | Dùng khi adapter có `OnStructureImpact` | Gemini |
| `u.owed` trong `Profiles` | Thưởng chờ ghi, chỉ ở bộ nhớ máy chủ | Codex |
| `MechBody.held()` | Liệt kê model đang giữ ngân sách lưới, in ra khi hết chỗ | Codex, Gemini |
| `CityKit.luau` (mô-đun của Gemini) | Vũng nước là lớp ướt mỏng thay cho đĩa đen | Gemini xem lại |
| `Telegraph.hide` | Ẩn đĩa cảnh báo của bản đồ khi đã có vòng mới | Gemini |

Không đổi RemoteEvent, định dạng gói tin, cấu trúc hồ sơ đang dùng hay mức thưởng.

## Codex cần quyết
1. **Survival trả gấp 2,3 lần Cảng Đêm mỗi giờ và bot không thua.** Số liệu trong `CLAUDE_ECONOMY090.md`.
2. **Bậc 3 trả ít hơn bậc 1.**
3. Có nối `Progress.luau` vào máy chủ không, và chọn một mốc đổi tuần: thứ Hai hay thứ Năm.

## Codex cần làm
1. Gộp nhánh, chạy lại `tools/build.py`.
2. Gỡ lệnh QA (`trial()`) trước khi đóng gói phát hành.

## Gemini cần biết
1. **Lưới và ảnh Editable dùng chung một ngân sách trên máy khách.** Trong trận chỉ còn dư khoảng 3 ảnh 1024. Mỗi lưới hoặc ảnh môi trường dựng bằng Editable có thể làm mất hình Kaiju. `World092BudgetGovernor` nên nhường trước khi trận bắt đầu.
2. Thượng Hải có hai bảng Neon trống, rất chói trong mọi góc nhìn: tấm vàng 1×16×7 ở (68, 24, 34) trong `Shanghai080_NanpuAndModularDetails`, và một cột xanh lơ sau lưng robot.
3. Vài nhà phẳng màu đen.

## Chặn phát hành
- **Quyền sử dụng:** thiết kế robot và Kaiju thuộc hãng phim. Phải thay thiết kế hoặc xin phép.
- Chưa có Asset ID, vì chưa được phép tải lên.
- Chưa thử trên điện thoại, máy yếu, mạng thật và DataStore thật.
