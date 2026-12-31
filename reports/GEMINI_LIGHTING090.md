# BÁO CÁO THỜI TIẾT, ÁNH SÁNG & BẢN SẮC 4 BẢN ĐỒ (`GEMINI_LIGHTING090`)

- **Modules:** [`src/client/World090StreamingManager.luau`](../src/client/World090StreamingManager.luau) (`applyMapWeather`) · [`src/client/WeatherSystem080.luau`](../src/client/WeatherSystem080.luau) · [`src/client/WorldHongKong080.luau`](../src/client/WorldHongKong080.luau).
- **10 Preset Thời Tiết × 4 Bản Đồ × 3 Profile (`120/120` tổ hợp PASS trong `W090_T03`):**
  `ClearMorning`, `Overcast`, `Sunset`, `BlueHour`, `Night`, `LightRain`, `HeavyRain`, `Thunderstorm`, `CoastalFog`, `EmergencyBlackout`.
- **Tách riêng bảng màu & hậu kỳ cho từng bản đồ (KHÔNG dùng chung một `ColorCorrection`):**
  - **New York:** Tông ấm-đô thị phản chiếu kính & LED Times Square (`tint=(246,236,224)`).
  - **Shanghai:** Tông xanh lạnh ven sông Hoàng Phố, sương xa Lục Gia Chủy (`tint=(232,242,252)`).
  - **Hong Kong:** Độ ẩm cao, trời mưa xanh xám cân bằng ánh tungsten ấm, **không phủ neon tím-xanh toàn khung** (`tint=(236,246,248)`).
  - **Vịnh Hạ Long:** Xanh ngọc tự nhiên, sương dịu nhiều lớp, độ tương phản nhẹ (`tint=(232,250,246)`).
- **Rào chắn khả năng đọc combat (Lite & Cinema):** `ambientFloor >= 90` (không bao giờ tối đen mất silhouette robot/Kaiju), `bloomIntensity <= 0.26` (không chói che đòn đánh), `fogDensity <= 0.38`, tự tắt `ColorCorrection` & bóng đổ nặng trên profile `LITE`.
- **Ảnh kiểm chứng `[BLENDER RENDER]`:** [`art/hongkong080/renders/HK3_3LightingPresets_Strip.png`](../art/hongkong080/renders/HK3_3LightingPresets_Strip.png) · [`renders/halong_overhaul/HaLong_6LightingPresets_Sheet.png`](../renders/halong_overhaul/HaLong_6LightingPresets_Sheet.png).
