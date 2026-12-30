# GEMINI_TRAFFIC070 — Hệ Thống Giao Thông Sống 3 Tầng (Near / Mid / Far)

## 1. Mô Hình Giao Thông Đô Thị (`WorldCombatAdapter070.luau` + `CitySimulation.luau`)
- **Phân tầng mô phỏng theo khoảng cách camera (`W70_10`):**
  - **Near (`d < 95u`):** Cập nhật mỗi khung hình (`1×`), kiểm tra tránh xe trước mặt (`ahead < 13u, lat < 3.6u`), dừng đèn đỏ giao lộ, rẽ trái/phải có hồi chiêu (`turnCooldown = 3.5s`).
  - **Mid (`95u ≤ d < 185u`):** Cập nhật mỗi 2 khung hình (`2×` bước thời gian bù), giữ mạch giao thông trung cảnh mượt nhưng tiết kiệm CPU 50%.
  - **Far (`d ≥ 185u`):** Cập nhật mỗi 4 khung hình (`4×` bước thời gian bù), giảm tải 75% cho Intel UHD / Mobile.
- **Chuyển hướng sau va chạm & sập nhà:** Khi một tòa nhà chuyển sang `Rubble` hoặc đoạn cầu vượt hỏng (`blockedEdges[edgeId] = true`), toàn bộ xe tự kích cờ `rerouted = true`, tăng tốc sơ tán (`1.28×`) và chạy vòng quanh vùng nguy hiểm.

## 2. Kết Hợp Tương Tác Vật Lý & Đô Thị Trực Quan
- Trong `WorldShanghai.luau` & `WorldNewYork.luau`, nhóm phương tiện đặt sẵn sát chân robot tại điểm đáp `(0,47)` (taxi xanh Thượng Hải, taxi vàng NYC, xe buýt, NYPD, xe cứu thương, xe cứu hỏa FDNY) phản ứng ngay theo hướng lực thông qua `CitySimulation.ApplyForceImpulse` và `WorldCombatAdapter070:dispatch`.
- **Kiểm chứng CLI (`W70_10`, `W70_14`, `CS06`):**
  - Phân bố thực tế cả 3 tầng hoạt động đồng thời: `Traffic(Near=10, Mid=7, Far=2)`.
  - Stress test **60 phương tiện đồng thời** cùng 6 tòa nhà sập: `0` lỗi, `runtimeAlloc = 0`.
  - Hướng đẩy vật lý chuẩn (`CS06`): xe bị đẩy đúng chiều `+X` (`-65.0 → -59.0`).
  - `[CHỜ ROBLOX STUDIO PLAY]`: Kiểm tra trực quan luồng xe & mượt hình trên Play Mode trong `build/TitanSync_World070_MasterQA.rbxlx`.
