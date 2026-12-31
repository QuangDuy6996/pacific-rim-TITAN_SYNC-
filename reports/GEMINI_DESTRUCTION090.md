# BÁO CÁO HỆ THỐNG PHÁ HỦY CÔNG TRÌNH & 22 VẬT THỂ ĐƯỜNG PHỐ (`GEMINI_DESTRUCTION090`)

- **Modules:** [`src/client/ProgressiveDestruction090.luau`](../src/client/ProgressiveDestruction090.luau) · [`src/client/StructuralDestruction080.luau`](../src/client/StructuralDestruction080.luau) · [`src/client/PropPhysics080.luau`](../src/client/PropPhysics080.luau) · [`src/client/TimedVFX080.luau`](../src/client/TimedVFX080.luau).
- **10 Thành Phần Kết Cấu & 10 Trạng Thái (`0..9`):**
  - Thành phần: `Glass`, `Signage`, `Facade`, `PartitionWall`, `LoadBearingWall`, `Columns`, `Beams`, `FloorSlabs`, `Core`, `Foundation`.
  - Trạng thái: `0=Intact`, `1=SurfaceDamage`, `2=GlassBreak`, `3=WallCrack`, `4=FacadeLoss`, `5=LocalStructuralDamage`, `6=PartialFloorCollapse`, `7=SevereInstability` (cảnh báo nghiêng `1.4s` trước khi sập), `8=BuildingCollapse`, `9=StableRubble`.
- **Quy Luật Vật Lý Đã Kiểm Chứng (`W090_T04` PASS):**
  - Chạm nhẹ (`impulse < 40`) chỉ làm xước/vỡ kính cục bộ (`state <= 2`), **tuyệt đối không làm sập tòa nhà**.
  - Đấm tầng 8 chỉ làm vỡ kính/mặt dựng **tầng 8**, các tầng `1..7` và `9..16` giữ nguyên `100%`.
  - Đòn nặng tầng thấp (`confirmed == true`) làm tụt `supportScore < 42` → chuyển qua pha cảnh báo mất ổn định (`state = 7`) → sập (`state = 8`) → đống đổ nát ổn định (`state = 9`).
  - **22 loại vật thể đường phố** (`StreetLamp`, `TrafficSignal`, `Car`, `Truck`, `Bus`, `Taxi`, `Ambulance`, `Fence`, `Tree`, `ShopGlass`, `BusShelter`, `PowerPole`, `Signboard`, `Container`, `Crane`, `Overpass`, `Ship`, `Boat`, `Pier`, `Buoy`, `Bollard`, `Pipe`) có phản ứng riêng biệt (**ô tô/taxi chạm nhẹ chỉ biến dạng, `0` tự nổ**; cột đèn cong/đổ; cây rung/bật gốc; đường nứt/tạo hố `applyRoadImpact`).
- **Tối ưu & An toàn:** Trần bể mảnh vỡ `debrisCap = 120`, không mô phỏng hàng vạn gạch rời, `0 runtime Instance.new`, xác thực server qua cờ `confirmed`.
