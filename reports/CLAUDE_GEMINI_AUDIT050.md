# Kiểm tra phần bàn giao của Gemini (Alpha 0.5.0)

Kiểm bằng cách mở từng tệp thật ngày 29/12/2026, chỉ đọc, không sửa `TITAN_WORLD050`. Mã nguồn đối chiếu: `feature/world050` tại `6fd6ddb`. Nhãn: PASS, PARTIAL, FAIL, NOT TESTED.

## Kết luận

Tệp Blender và texture sạch, dùng được làm tư liệu. Bản Roblox của Gemini chỉ là khối dựng thô nên ba thành phố, thợ bảo trì và phần phá hủy đã được làm lại. Gemini chưa từng mở Studio Play, vì vậy các kết quả "PASS" trong bàn giao chỉ có giá trị ở mức mô phỏng.

## Tệp Blender (17 tệp, mở bằng Blender 5.3.1)

| Hạng mục | Kết quả | Bằng chứng |
|---|---|---|
| Mở được, không lỗi | PASS | 17/17 |
| Liên kết texture | PASS | 0 ảnh mất trong 17 tệp |
| Vật liệu đen, tỉ lệ chưa áp dụng, vật chồng đúng chỗ | PASS | 0 trường hợp trong 17 tệp |
| Vật thể không có vật liệu | PARTIAL | `Environment_Asset_Library_V2`: 11 vật |
| Vật thể không có UV | PARTIAL | 25 vật trong mỗi tệp `Shatterdock07_V3`, `HaLong_DenseBay`, `NewYork_DenseCity`, `Shanghai_DenseCity`; 26 trong `Dock07_QA040`, `Stride040` |
| Một lưới dưới 20.000 tam giác (giới hạn MeshPart) | PARTIAL | Vượt: giàn giáo 30.796, thợ 24.312, đoàn xe Thượng Hải 31.480 |
| Pháp tuyến ngược | NOT TESTED | Chưa đo riêng |

## Texture PBR (115 tệp)

| Hạng mục | Kết quả | Bằng chứng |
|---|---|---|
| Số lượng và cỡ | PASS | 50 + 38 + 27, tất cả 512×512 |
| Ảnh hỏng hoặc đen | PASS | 0; 9 ảnh kim loại là một màu đều, đúng với loại vật liệu |

## GLB xuất ra (59 tệp)

| Hạng mục | Kết quả | Bằng chứng |
|---|---|---|
| Đọc được, độ dài đúng | PASS | 59/59 |
| Có UV | PARTIAL | 12 tệp không có; 6 trong đó là lưới va chạm nên không cần |
| Ngân sách 10.000 tam giác của Gemini | FAIL | `CatwalkModule_V3` LOD0 30.796 và LOD1 13.252; `TechCrew_PPE_V3` LOD0 24.312 và LOD1 10.938 |
| Đưa vào Roblox | NOT TESTED | Cần tải lên tài khoản, chưa được phép |

## Mã nguồn Luau

| Hạng mục | Kết quả | Đã xử lý |
|---|---|---|
| Phím F1–F4 và `WorldSwitch` trong trận thường | PASS | Chỉ chạy trong Studio khi có `workspace.WorldQA` |
| Ba bản đồ | FAIL (hình ảnh) | Làm lại: `CityDress`, `CityKit`, `Facade`, `WorldTerrain`, `WorldHaLong` |
| Phá hủy (`WorldDestructionSystem`) | FAIL (chưa nối chiến đấu) | Thay bằng `CityLife`, nối với đòn máy chủ đã xác nhận |
| Giao thông (`TrafficController`, `CitySimulation`) | PARTIAL | Xe trong trận do `CityLife` chạy; mô-đun cũ giữ nguyên, không nối |
| Thợ bảo trì (`MaintenanceWorkers`) | FAIL | Thay bằng `HangarCrew` |
| Nhà chứa V3 | PARTIAL | Bố cục được giữ; cảnh dựng lại trong `HangarSet`, `HangarLive` |
| `WorldMapUI`, `WorldLabUI` | PARTIAL | Chỉ dùng cho QA |

## Tám giới hạn Gemini ghi lại

| # | Giới hạn | Tình trạng |
|---|---|---|
| 1 | Chưa thử Studio | Đã thử: cả ba bản đồ chạy trong Play |
| 2 | Bản Roblox kém bản Blender | Đã thu hẹp; xem ảnh `reports/preview050/` |
| 3 | Hai lưới quá lớn | Còn nguyên ở tệp gốc; bản tích hợp không dùng hai lưới này |
| 4 | Trụ cầu Brooklyn lệch Z | Không còn ảnh hưởng: cầu New York đã dựng lại |
| 5 | Phá hủy, nhà chứa chưa nối | Đã nối |
| 6 | Chỉ đổi 5 trạng thái, dùng lại mảnh vỡ | Nhà giờ gãy, nghiêng về phía bị đánh và để lại phần đổ nát |
| 7 | Giao diện bản đồ chỉ cho QA | Giữ nguyên |
| 8 | Tệp chưa theo dõi, F1–F4 | Đã kiểm, có khóa |
