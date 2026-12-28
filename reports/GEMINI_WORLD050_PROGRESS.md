# GEMINI WORLD050 — Checkpoint Tiến độ (`feature/world050`)

## Mốc M0 — Xác minh bản gốc, tham chiếu địa danh & ảnh gốc Dock 07
- **Commit gần nhất:** `225e0fd` (base sạch đã xác minh có Cảng Đêm hoạt động; chưa sửa mã trên `feature/world050`).
- **Map đang mở được:** `build/TitanSync.rbxlx` (Dock 07 gốc; spawn Mech `(0, 0, 47)`, lõi/cửa hangar `(0, 0, 144)`).
- **Vừa hoàn thành & kiểm chứng:** Tạo worktree `../TITAN_WORLD050` trên nhánh `feature/world050`, trích xuất tọa độ gameplay thực tế từ `Battle.luau`, tra cứu địa lý thực 3 địa danh + 3 video vào `reports/WORLD050_REFERENCES.md`, dựng `tools/render_csv_scene.py` chụp 3 ảnh BEFORE gốc Dock 07 ở 3 góc khóa tọa độ.
- **Công cụ đang chặn:** Không có công cụ Roblox MCP trong phiên này → sử dụng Rojo + Lune + Luau để xuất & kiểm chứng `.rbxlx` QA mở trực tiếp trong Studio, kết hợp Blender 5.3 render trực quan cùng tọa độ CSV/mesh.
- **Việc cụ thể đầu tiên tiếp theo (M1):** Dựng kiến trúc module môi trường (`WorldConfig`, `WorldShared`, `WorldShanghai`, `WorldNewYork`, `WorldHaLong`) + trình xuất QA 3 map & khối thô chơi được cả 3 chiến trường.
