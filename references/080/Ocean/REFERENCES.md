# M02 REFERENCE LIBRARY — ĐẠI DƯƠNG, SÓNG & PHẢN ỨNG NƯỚC (`references/080/Ocean/`)
> Tag: `REFERENCE` — Tham chiếu sóng biển, Kelvin wake, rotor downwash trực thăng và tương tác cơ thể khổng lồ với mặt nước cho M06–M07.

## 1. Đặc trưng thủy động lực học áp dụng vào `HaLongOcean080`
| Hiện tượng | Nguồn tham chiếu | Công thức / Tầng hiệu ứng áp dụng |
|---|---|---|
| **Sóng chữ V (Kelvin Wake)** | Aerial Ship Wake / `1798594567699 @ 00:10` | Góc mở ~19.5° sau thân tàu/mech khi chạy; cường độ bọt tỷ lệ thuận `speed² × contactArea` |
| **Gió cánh quạt trực thăng (Rotor Downwash)** | Helicopter Rotor Wash / `1798555067058 @ 00:06–00:08` | Tạo vòng lõm xoáy tròn, bọt trắng đẩy tỏa 360° + màn sương bụi nước tầm thấp tán xạ ánh đèn pha |
| **Tiếp nước khối lượng lớn (Water Entry)** | Heavy Ocean Impact / `1798555067058 @ 00:10` | Cột nước + màng nước cong hướng lực + vòng sóng xung kích + nước nhỏ giọt dài từ giáp vai (`armor runoff`) |
| **Ngã & quật trong nước** | `1798594567650 @ 00:04–00:06` | Màn nước trễ dài, bọt khí nổi dưới mặt nước, nước đục phù sa vùng nông (`depth < 9u`) |
| **Độ sâu ngang hông chuẩn** | `live.json` (`SEA=13.02u`, `Gipsy=27u`, `Kaiju=26.3u`) | 48.2% – 49.5% ngập trong đấu trường chính; bờ đảo nông 15–22%; rãnh sâu Kaiju 65–85% |
