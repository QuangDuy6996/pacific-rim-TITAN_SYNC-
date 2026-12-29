# Hiệu năng (Alpha 0.5.0)

Máy đo: i5-12450H, Intel UHD, RAM 16 GB. Roblox Studio Play, khung hình 1013×748, Gipsy LOD0 (67.960 tam giác). Đo bằng `RenderStepped`, 12 giây mỗi mục (phim 36 giây, lần đo Hạ Long thứ hai khoảng 7 giây), không quay màn hình. Nhà chứa đo ở hai thời điểm liền nhau trong một lần chạy. ROBLOX PLAY, chưa phải Roblox Player và chưa đo điện thoại.

| Cảnh | Mức | FPS trung bình | p95 | p99 | Khung tệ nhất | Bộ nhớ |
|---|---|---|---|---|---|---|
| Nhà chứa | Cinema | 59,2 | 28,7 ms | 30,5 ms | 31,5 ms | 3.713 MB |
| Nhà chứa | Lite | 58,0 | 27,5 ms | 41,4 ms | 42,2 ms | 3.712 MB |
| Phim trước trận, 36 s | Cinema | 55,2 | 36,2 ms | 43,5 ms | 153,8 ms | 3.760 MB |
| Thượng Hải, trong trận | Cinema | 60,0 | 18,1 ms | 18,6 ms | 25,1 ms | 3.742 MB |
| Thượng Hải, trong trận | Lite | 60,0 | 18,0 ms | 18,7 ms | 25,5 ms | 3.851 MB |
| New York, trong trận | Cinema | 60,0 | 18,1 ms | 18,8 ms | 19,8 ms | 3.758 MB |
| New York, trong trận | Lite | 60,0 | 18,3 ms | 19,0 ms | 19,8 ms | 3.839 MB |
| Hạ Long, trong trận | Cinema | 51,8 và 58,9 (hai lần) | 42,1 và 28,0 ms | 44,1 và 31,0 ms | 54,5 ms | 3.850 MB |
| Hạ Long, trong trận | Lite | 55,8 | 34,0 ms | 43,5 ms | 140,6 ms | 3.857 MB |

Bộ nhớ là của cả tiến trình Studio, gồm Studio, máy chủ và client.

## Đọc kết quả

- Hai thành phố đạt 60. Hạ Long **chưa giữ được 60 ổn định**. Tắt lần lượt gương nước, sóng, hạt, bóng và hậu kỳ không làm thay đổi rõ ràng, nên chưa kết luận được nguyên nhân. Nghi ngờ: mức đồ họa tự động của Studio tăng dần tới khi chạm giới hạn card đồ họa.
- Lite chưa nhẹ hơn Cinema một cách đo được trên máy này, vì 60 là trần. Muốn biết phải đo trên máy yếu hơn.
- Khung 154 ms xuất hiện lúc phim đổi từ nhà chứa sang bản đồ.
- Studio để đồ họa tự động: khoảng 30 giây đầu ở mức thấp nên kim loại phẳng và ngả đỏ, sau đó mới có phản xạ. Đây là hành vi của engine.

## Giới hạn lưới tự dựng

`EditableMesh` tại client chỉ có khoảng bảy lưới chưa cố định kích thước lúc bắt đầu. Vì vậy máy của người chơi dùng LOD0, quái và máy đồng đội dùng LOD2. Leatherback cạnh Gipsy và cạnh Striker xuống LOD2 (8.998 tam giác), cạnh Atlas thì giữ được LOD1 (25.997). Nguồn: [hạn mức](https://devforum.roblox.com/t/how-much-editablemesh-you-can-create/3982856), [bộ nhớ](https://devforum.roblox.com/t/editable-mesh-memory-budget-reached/3469104), [tài liệu](https://create.roblox.com/docs/en-us/reference/engine/classes/EditableMesh.md). Giới hạn này biến mất khi model được tải lên thành MeshPart, việc đó cần bạn cho phép.
