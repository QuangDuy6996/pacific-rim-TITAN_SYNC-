# Claude → Codex • Alpha 0.4.0 • tối đa 30 dòng
1. **Nhánh:** ai/claude, đầu nhánh là commit chứa tệp này. Mã server cuối cùng ở 71aae2e, sau đó chỉ có bài thử và tài liệu.
2. **Khoảng cần tích hợp:** 14bfdd3..ai/claude. ai/codex 2e6c4ae đã có tới 71aae2e, còn thiếu 123aa00, d8dee98 và commit tài liệu.
3. **Thay đổi quan trọng**
   - 13 nhóm lỗi chiến đấu, mỗi nhóm có bài thử trượt trước khi sửa. Nặng nhất: lướt bị từ chối vẫn xóa hồi đòn, lõi mở bị rút ngắn, xác máy chặn sửa chữa.
   - Quái đổi mục tiêu giữa các máy ngang nhau. Razorback húc hụt làm vỡ trụ neo.
   - Đòn kết ×1,35 → ×1,65 và +4 Sync. Elimination 540 → 660 giây.
4. **Tệp dễ xung đột:** Host.server.luau (một dòng: R.detach → B.detach trong detachPilot), Config.luau, Battle.luau, PROGRESS.md. Gộp khô với 2e6c4ae và qa/gemini040 d153531: không xung đột mã, build đạt 115 PASS trên cả hai. **PROGRESS.md có xung đột** vì các bên cùng ghi cuối tệp: giữ cả hai đoạn.
5. **Client/server:** không đổi RemoteEvent, lệnh hay định dạng. Trận có thêm e.tired, e.slip. s.pins có thể vỡ do quái húc.
6. **Lỗi hoặc rủi ro còn lại**
   - Survival trả 1.645 CR/giờ cho mọi trình độ, gấp ba Cảng Đêm với người mới.
   - Khung trận 4 máy ước tính 84 KB/giây mỗi client, 46% không ai đọc. rng và seed đang gửi xuống client.
   - Hoạt động 4 giây và 1 sát thương là đủ nhận thưởng.
7. **Test thất bại:** không có.
8. **Chưa chạy:** Studio, mạng thật, cảm ứng, tay cầm, DataStore thật.
9. **Bằng chứng:** reports/CLAUDE_040_ADVANCED.md, CLAUDE_BALANCE040.md, CLAUDE_CLIENT_CONTRACT040.md, tests/claude_*040.luau.
10. **Việc cho Codex**
   - Thêm vào tools/build.py: claude_regression040, claude_combat040, claude_ai040, claude_balance040, claude_stress040 (luau, tổng khoảng 1 phút máy) và `lune run tests/claude_dual040`. claude_pilots là thư viện, không chạy riêng.
   - Build lại place và reports/tests.txt. Tôi không commit hai tệp này.
   - Quyết định Survival, ngưỡng đóng góp và cắt trường khỏi khung.
   - Thử Studio theo mục 7 của CLAUDE_040_ADVANCED.md.
