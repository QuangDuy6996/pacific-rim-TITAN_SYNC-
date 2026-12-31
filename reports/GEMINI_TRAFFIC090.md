# BÁO CÁO HỆ THỐNG GIAO THÔNG ĐÔ THỊ & HÀNG HẢI (`GEMINI_TRAFFIC090`)

- **Modules:** [`src/client/TrafficDirector080.luau`](../src/client/TrafficDirector080.luau) · [`src/client/HongKongLivingCity080.luau`](../src/client/HongKongLivingCity080.luau) · [`src/client/HaLongLivingBay080.luau`](../src/client/HaLongLivingBay080.luau).
- **Đúng luật giao thông từng địa phương:**
  - **New York & Shanghai:** Lái xe bên phải, tuân thủ đèn giao thông theo pha NS/EW, đèn pha tự bật khi mưa/đêm, xe cứu thương/cứu hỏa/cảnh sát chạy tới rìa vùng nguy hiểm (dừng ngoài bán kính sập).
  - **Hong Kong:** Triển khai đúng luật **lái xe BÊN TRÁI (`KEEP LEFT`)** — làn hướng Nam (`+Z`) ở `X = -18.5 / -10.5`, làn hướng Bắc (`-Z`) ở `X = +10.5 / +18.5` với xe buýt hai tầng đỏ & taxi đỏ-bạc; tuân thủ đèn tín hiệu dưới cầu bộ hành `Z = 8`, bật đèn phanh đỏ khi dừng và tự chuyển làn sang trục song song `X = ±98` khi đại lộ bị chắn (`12` lần đổi tuyến xác minh trong `hongkong080_master_suite`).
  - **Tuyến hàng hải:** 2 phà Star Ferry chạy ngang Victoria Harbour nối xung sóng với `HaLongDynamicWater080` + đội tàu cá/du thuyền/tuần tra Hạ Long tự vòng tránh vùng chiến đấu.
- **Hiệu năng:** Cập nhật hàng loạt bằng `workspace:BulkMoveTo`, `0 runtime Instance.new`, dọn sạch `0` rò rỉ sau 30× đổi map.
