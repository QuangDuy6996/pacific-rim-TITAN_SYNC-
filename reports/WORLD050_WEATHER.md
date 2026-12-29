# BÁO CÁO THỜI TIẾT & ÁNH SÁNG PHÂN VÙNG — WORLD050 (NHÓM H & I: H01–I10)

## 1. Hệ thống Thời tiết (`src/client/WeatherController.luau`, H01–H10)
- Hỗ trợ 9 trạng thái khí hậu (`Clear`, `Cloudy`, `LightRain`, `HeavyRain`, `SeaStorm`, `MorningMist`, `NightFog`, `HighWind`, `Thunderstorm`) + **chuyển mượt theo thời gian** `TransitionTo(state, durationSec)` (H10).
- **Tối ưu hạt mưa:** Khối emitter `160×1×160` tự bám theo tọa độ camera (`camPos`), giảm 45% mật độ ở `Balanced` và tắt sạch ở `Lite` hoặc `ReduceFX` để bảo toàn tầm nhìn chiến đấu.
- **Chớp sáng an toàn:** Giới hạn khoảng cách tối thiểu `7.5s` giữa hai tia chớp + có tùy chọn tắt hoàn toàn `SetLightningEnabled(false)`.

## 2. Ánh sáng Điện ảnh & Phân vùng Điện (`src/client/LightingZones.luau`, I01–I10)
- Đủ 10 kịch bản ánh sáng (`Dawn`, `Day`, `Sunset`, `Dusk`, `CityNight`, `IndustrialPort`, `RedAlert`, `ZoneBlackout`, `Emergency`, `PowerRestore`).
- **6 phân vùng nguồn điện độc lập:** `Hangar`, `Docks`, `Residential`, `FinancialDistrict`, `Bridge`, `EvacuationRoute` — cho phép tắt điện từng khu vực (`BlackoutZone(zone)`) mà không làm mất khả năng đọc đường sơ tán hay silhouette robot màu tối, và khôi phục điện tuần tự từng khu (`StartPowerRestore()`).
