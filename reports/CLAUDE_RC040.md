# Claude • Bản ứng viên Alpha 0.4.0 (qa/claude-rc040)
Worktree ../TITAN_RC040. Nền 312809e. Giao việc: ai/codex 225e0fd, reports/CLAUDE_RC_ASSIGNMENT.md.
Mọi kết quả dưới đây là mô phỏng trên máy (Luau, Lune, Blender). Chưa thử Studio trừ khi ghi rõ.

## Tiến độ
| Mục | Trạng thái | Commit |
|---|---|---|
| 1. Tích hợp | Xong | 0635f10 (Claude 7236a13), e63f107 (Gemini 8c3354a) |
| 2. Rig, camera, nước, cinematic | Đang làm | |
| 3. Hero RC, Blender, loader | Chưa | |
| 4. Gameplay, mạng, Survival | Chưa | |
| 5. Kiểm thử tổng | Chưa | |
| 6. Bàn giao | Chưa | |

## Mục 1
- PROGRESS.md giữ đủ cả ba bên. Danh sách QA của Gemini đánh số lại 5–7 vì trùng số 4.
- Rig.luau chỉ xung đột một dòng vung tay. Giữ gaitSample: dấu của nó đã đúng (tay ngược chân), trùng ý sửa của Codex. LOD xa giữ bước chân âm theo Z của 312809e.
- build/TitanSync.rbxlx và reports/tests.txt tạo lại từ nguồn. tools/build.py đạt 148 PASS, 30 script nhúng khớp nguồn.
