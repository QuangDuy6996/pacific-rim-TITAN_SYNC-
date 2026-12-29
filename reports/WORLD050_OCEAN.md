# BÁO CÁO ĐẠI DƯƠNG & TƯƠNG TÁC MẶT NƯỚC — WORLD050 (NHÓM G: G01–G10)

- **Module độc lập:** `src/client/OceanController.luau` (tương thích 100% với `WorldMeta.sampleSurface`).
- **Tính năng triển khai:**
  - **G01 Độ sâu theo màu sắc & dữ liệu:** `GetWaterDepth(x, z)` trả chiều sâu thực theo vùng địa lý (`HaLong`: cạn `2.5u` ven làng nổi → luồng `9.0u` → vịnh sâu `28.0u`; `Shanghai`: `18.0u`; `NewYork`: `22.0u`) khớp 3 lớp màu nước trong `WorldHaLong.luau`.
  - **G02–G04 Sóng nhiều lớp & bọt ven bờ:** `GetWaterHeight(x, z, t)` tổng hợp 3 tần số sóng xác định nhân với `weatherAmp` và thủy triều `tideOffset` (`SetTide`).
  - **G05–G07 Pool vòng sóng & vệt tàu/Boss:** Object pool cố định **28 Part** (`16` vòng sóng lan tỏa `SpawnRipple` + `12` vệt nước `SpawnWake` + `SpawnWaterImpact` khi Boss trồi lên/robot ngã) → **0 runtime `Instance.new`**.
  - **G08–G10 Thủy triều, phản ứng thời tiết & tối ưu Mobile:** `SetWeatherIntensity` nối trực tiếp với `WeatherController.GetState().waveAmp`; tự giới hạn pool ở `Lite` (`6/4`) và `Balanced` (`10/8`).
- **Giao diện bàn giao Claude:** Claude gọi `SpawnRipple` / `SpawnWake` / `SpawnWaterImpact` khi sự kiện chân robot hoặc Boss chạm nước; môi trường đảm nhận phần hiển thị mặt nước.
