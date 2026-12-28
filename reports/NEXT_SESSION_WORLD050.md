# NEXT SESSION CHECKPOINT — WORLD050 (ALPHA 0.5.0 → 0.6.0)

- **Workspace & Nhánh:** `C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD050` · Branch `feature/world050`
- **Trạng thái Giai đoạn:** Đã hoàn tất trọn bộ **GĐ1 → GĐ8** (Nhóm **A01 → T10**) ở phạm vi CLI, Luau, Lune, Rojo và Blender 5.3; đủ **6 Place QA `.rbxlx`**, **5 file `.blend`**, **150 module kiến trúc E01–E10**, **10 Texture PBR**, **10 Prototype Nhóm D**, **4 video demo MP4**, và **27+ ảnh kiểm định**.
- **Quyết định kỹ thuật quan trọng đã chốt:**
  - Tách 100% tính năng mới thành các module client độc lập (`World*`, `Destruction*`, `OceanController`, `WeatherController`, `LightingZones`, `CitySimulation`, `EnvAudio`, `HangarFacility`, `WorldMapUI`, `WorldOptimizer`, `WorldBridge`, `WorldLabUI`, `WorldPrototypes`); không chạm `src/server/` hay bất kỳ file combat/rig/camera/cinematic nào của Claude/Codex.
  - Mọi hệ thống hiệu ứng/mô phỏng (`DebrisPool`, `OceanController`, `CitySimulation`, `EnvAudio`) dùng Object Pooling cố định → **0 runtime `Instance.new`** và `0` đèn đổ bóng động.
  - Do phiên này có 2 tiến trình `RobloxStudioBeta` đang mở sẵn và không có Roblox MCP, mọi file `.rbxlx` đều dùng native Roblox Parts đúng kích thước để mở ngay offline 100% mà không chờ upload MeshPart.
- **Các bài kiểm thử CHƯA chạy (dành cho phiên tiếp theo có Roblox Studio riêng / Codex):**
  1. Mở `build/TitanSync_WorldLab050.rbxlx`, `QA_Shanghai.rbxlx`, `QA_NewYork.rbxlx`, `QA_HaLong.rbxlx`, `QA_Hangar.rbxlx`, `QA_Destruction.rbxlx` trong Roblox Studio kiểm tra trực quan ánh sáng, nước, phá hủy và Hangar 3D.
  2. Đo FPS thực tế & frame time p95 trên PC và Mobile Emulator cho 3 preset `Cinema` / `Balanced` / `Lite`.
  3. Nối `WorldBridge.luau` và `HangarFacility` API với nhánh mech/cinematic `qa/claude-mech050` của Claude trong nhánh tích hợp của Codex.
  4. Xin phép người dùng trước khi upload các gói `.glb`/`.fbx` và Texture PBR từ `art/world050/` lên Roblox Asset Manager.
- **Việc cụ thể đầu tiên khi tiếp tục phiên:** Mở `build/TitanSync_WorldLab050.rbxlx` trong Roblox Studio, chạy walkthrough thực tế 3 map (`F1..F4`) và ghi kết quả FPS p95 vào `reports/WORLD050_PERFORMANCE.md`.
