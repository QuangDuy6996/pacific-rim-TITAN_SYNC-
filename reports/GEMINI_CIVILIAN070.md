# GEMINI_CIVILIAN070 — Hệ Thống Dân Thường 10 Hành Vi & Sơ Tán An Toàn

## 1. 10 Trạng Thái Hành Vi (`WorldCombatAdapter070.luau`)
- **Nhịp sống trước trận (5 hành vi):** `Walk`, `Chat`, `WaitBus`, `Crosswalk`, `Work` (rải đều hai bên vỉa hè đại lộ `X=±32..±36`, không đứng tụ thành một cụm).
- **Phản ứng khi trận chiến bùng nổ (5 hành vi):** `ObserveMech` → `Panic` (bán kính `6×radius`) → `Flee` / `EvacAssist` (bán kính `3.5×radius`) → `Shelter` (tới 1 trong 4 lối thoát an toàn ở 4 góc bản đồ `±104, ±114`).
- **Quy chuẩn an toàn & thẩm mỹ:** Không mô phỏng cảnh thương vong bạo lực; dân thường phản ứng hoảng loạn, hỗ trợ nhau rời vùng nguy hiểm và trú ẩn sạch sẽ.

## 2. Chống Dồn Cụm & Chống Xuyên Tường (Zero Wall-Clipping)
- **Tách đám đông `O(1)` (`Anti-Clump`):** Kiểm tra giãn cách vòng tròn hàng xóm kế tiếp (`sd < 2.4u` đẩy nhẹ hướng tách `0.45`) giúp đám đông di chuyển tự nhiên mà không tốn `O(N²)`.
- **Chặn xuyên nhà (`_insideIntactBuilding`):** Trước mỗi bước di chuyển `(nx, nz)`, kiểm tra AABB mọi tòa nhà đang `colliderActive == true`; nếu vướng, tự trượt dọc trục `X` hoặc `Z` né mép tường.
- **Kết quả kiểm thử CLI (`W70_10`, `W70_14`, `HL14`, `T29`):**
  - `W70_10`: `32/36` dân chuyển trạng thái sơ tán/chạy trốn sau `UrbanLanding`, **`wallClips = 0`** trong 80 bước liên tục.
  - `W70_14`: Stress test **120 dân thường sơ tán** cùng 6 tòa sập & 60 xe: **`runtimeAlloc = 0`**, `0` crash.
  - Vịnh Hạ Long (`HL14`): `24/24` dân ven vịnh sơ tán an toàn vào vịnh trú ẩn.
  - Tương thích ngân sách `Lite (32)` / `Balanced (90)` / `Cinema (180)` từ `CivilianDirector060`.
