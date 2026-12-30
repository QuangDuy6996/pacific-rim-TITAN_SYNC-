# M02 REFERENCE LIBRARY — THƯỢNG HẢI (`references/080/Shanghai/`)
> Tag: `REFERENCE` — Nghiên cứu kiến trúc Lục Gia Chủy, Bến Thượng Hải, Cầu Nam Phổ, đường cao tốc trên cao và hẻm thương mại.

## 1. Nguồn tham khảo kiến trúc & đô thị (22 nhóm tham chiếu)
| ID | Khu vực / Công trình | Nguồn công khai | Chi tiết kiến trúc & tỷ lệ áp dụng vào M08 |
|---|---|---|---|
| SH-01 | Tháp Thượng Hải (Shanghai Tower) | Unsplash / Pexels Lujiazui Skyline | Mặt dựng kính xoắn 120° phân 9 vùng kỹ thuật (mechanical sky-lobby tối sáng xen kẽ), khối đế podium nhiều lớp |
| SH-02 | Tháp Truyền Hình Đông Phương Minh Châu | Lujiazui Architectural Refs | 3 chân trụ nghiêng + 3 khối cầu phát sáng hồng-cyan + ống trụ lõi thép mảnh + ăng-ten đỉnh |
| SH-03 | Tháp Trung Tâm Tài Chính Thế Giới (SWFC) | Lujiazui Night Photography | Dáng vát hai chiều thu đỉnh + khoảng rỗng hình thang đặc trưng đỉnh tháp + mặt kính xanh lam phản chiếu |
| SH-04 | Tháp Kim Mậu (Jin Mao Tower) | Shanghai Architectural Study | Kiến trúc phân tầng giật cấp kiểu tháp cổ Á Đông, khung kim loại đứng nổi khối rõ |
| SH-05 | Bến Thượng Hải (The Bund) | Unsplash Bund Night Rain | Dãy công trình tân cổ điển mặt đá sa thạch đèn vàng ấm dọc bờ tây sông Hoàng Phố tương phản Lục Gia Chủy đèn lạnh |
| SH-06 | Cầu Nam Phổ (Nanpu Bridge Spiral) | Alamy Nanpu Bridge Spiral | Nhánh dẫn xoắn ốc hình trụ đặc trưng + nhịp dây văng lớn bắc qua sông + vệt đèn đuôi xe đỏ-trắng |
| SH-07 | Đường cao tốc trên cao Diên An (Yan'an Elevated) | Shanghai Elevated Highway Night | Đèn LED xanh dương dọc gầm dầm cầu cạn, trụ cầu bê tông đôi, nhịp thoáng cho robot luồn/chạm |
| SH-08 | Phố thương mại Nam Kinh & hẻm ngang | Shanghai Street Level Night | Tầng trệt cửa hàng kính sáng ấm, biển hiệu gốc TITAN SYNC song ngữ nổi khối, mái hiên, lối sang đường |
| SH-09 | Chi tiết mái & tầng kỹ thuật | Rooftop Mechanical Study | Hệ HVAC công nghiệp, ống thông gió, bãi đáp trực thăng, cần trục lau kính, rào chắn bảo trì |
| SH-10..22 | Kho ảnh đối chiếu cục bộ `references/world050/shanghai/` | Đủ góc trên cao, tầm đường, cận cảnh, mưa đêm | **32 biến thể mô-đun kiến trúc** trong `ShanghaiModularCatalog080.luau`, tránh lặp hộp đơn điệu |

## 2. Quy chuẩn tỷ lệ & chiến đấu trong phố
- Đại lộ chính rộng `46–54u` (~1.7–2.0× chiều ngang vai mech), hẻm ngang rộng `18–24u`, khối podium cao `12–18u` (ngang bụng mech), cao ốc trung tầng `65–125u`, 4 landmark siêu cao `180–280u`.
- Vũng nước phản xạ mưa đêm (`Reflectance 0.35`, `Roughness 0.12`) trên mặt nhựa đường tối giúp tương phản silhouette mech.
