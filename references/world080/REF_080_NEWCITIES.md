# REF_080_NEWCITIES — Nghiên Cứu 3 Bản Đồ Mới (Tokyo · Hong Kong · San Francisco)

> Dữ liệu địa lý, kiến trúc, vật liệu và bảng màu nghiên cứu từ nguồn ảnh thực tế công khai (`unsplash`, `istockphoto`, `trip.com`, tư liệu đô thị Nhật Bản / Hong Kong / California) dùng cho giai đoạn P3 (`WorldTokyo080`, `WorldHongKong080`, `WorldSanFrancisco080`).

## 1. TOKYO (Shinjuku · Shibuya · Tokyo Bay)
- **Nguồn tham khảo chính:** Shinjuku skyline & Kabukicho alleys, Shibuya Scramble Crossing & elevated walkways, Yamanote/Inokashira elevated railway, Tokyo Metropolitan Expressway loops, Tokyo Bay industrial harbor.
- **Tỷ lệ & Bố cục chiến trường:** Giao lộ chéo trung tâm rộng `80u` (lấy cảm hứng Shibuya Scramble), đường tàu điện trên cao cắt ngang ở cao độ gầm `38.5u` (`> Boss 34.43u`) có đoàn tàu chạy, cụm tháp Shinjuku vát tầng (`76–104u`) xen kẽ dãy nhà thương mại thấp (`22–30u`), cầu vượt, công viên cây anh đào/xanh và mép vịnh công nghiệp phía Bắc.
- **Bảng màu & Ánh sáng (`ArtDirection080`):** Đêm mưa phản chiếu gương trên nhựa đường ướt; xanh tím đêm sâu `#141932`, neon hồng/đỏ nguyên bản `#ff3366`, cyan điện `#2ce6ff`, vàng ấm cửa sổ tàu điện. Hỗ trợ đầy đủ cả bản **Ban ngày** và **Đêm mưa**.

## 2. HONG KONG (Victoria Harbour · Central · Mid-Levels)
- **Nguồn tham khảo chính:** Victoria Harbour waterfront & Star Ferry piers, Bank of China/ICC triangular faceted towers, Central–Mid-Levels elevated pedestrian walkways, dense residential pencil towers, steep green mountain backdrop.
- **Tỷ lệ & Bố cục chiến trường (Biển → Cảng → Phố cao tầng):** Thiết kế mặt cắt liên tục từ **mặt biển Victoria Harbour** (`Z < -85`, ngập ngang gối robot `30%`), bước lên **bến phà & kè cảng** (`Z = -85..-50`), vào **đại lộ ven cảng rộng `78u`** và len sâu giữa **cụm chung cư dày đặc & cầu đi bộ nhiều tầng** (`Z = -40..+110`, gầm thoáng `38u`), phía Nam là **sườn đồi núi xanh** nâng cao tầng nhà bậc thang.
- **Bảng màu & Ánh sáng (`ArtDirection080`):** Xanh biển sâu `#0c354c`, mật độ đèn cửa sổ cao tương phản mạnh, bảng hiệu đèn treo dọc phố nguyên bản (cam, xanh lục, hồng phấn), ánh phà xanh-trắng trên mặt nước.

## 3. SAN FRANCISCO (Financial District · Steep Hills · Bay Bridge)
- **Nguồn tham khảo chính:** California/Lombard steep streets with cable car tracks, colorful Victorian hillside row houses, Financial District pyramid/stepped towers, Embarcadero waterfront piers, International Orange Art Deco suspension bridge & *Karl the Fog* marine layer.
- **Tỷ lệ & Bố cục chiến trường (Địa hình dốc & IK Claude):** Mặt đất có **độ dốc thật liên tục** dọc trục Bắc–Nam (từ mặt cảng `Y = 0` tại `Z = -120`, leo dốc đều ~`10°–14°` lên đồi phố `Y = +26u` tại `Z = +110`), đi kèm **API độ cao & pháp tuyến mặt đất** (`WorldHeightQuery080.sample(mapId, x, z) -> { height, normal, slopeDeg, surface }`) dành riêng cho hệ thống chân IK của Claude! Phía Tây-Bắc nổi bật **cầu treo vòm thép cam quốc tế** nguyên bản (`#c84628`) xuyên qua dải sương biển mỏng (`density ≤ 0.36`, không mù gameplay), dọc dốc là dãy nhà đa sắc kiểu Victorian, đường ray xe điện cáp & khu tài chính.
- **Bảng màu & Ánh sáng (`ArtDirection080`):** Xanh lạnh ven vịnh `#607c94`, sương biển trắng bạc kiểm soát độ dày, cam hoàng hôn/cầu treo ấm `#e87a3c`.
