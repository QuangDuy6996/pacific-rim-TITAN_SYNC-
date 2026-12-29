# TITAN SYNC 0.6.0 • Hangar, công nhân, phi công, buồng lái, máy ảnh, phim

Nhánh `qa/claude-master060`. Mọi thứ ở đây chỉ là hình ảnh ở máy người chơi, không đổi luật trận.

## Đã có
| Phần | Mã | Nội dung |
|---|---|---|
| Hangar V5 | `HangarFacility`, `HangarDress`, `HangarLive` | Nhiều tầng, cầu trục, sàn nâng, kho phụ tùng, đèn theo khu |
| Công nhân | `WorkerBody`, `WorkerMesh`, `HangarCrew` | 9 nghề, 3 dáng người, đồ bảo hộ, đi trên lối đi thật, dụng cụ chạm đúng mặt kim loại. Đếm trong Studio: 16 người ở Lite, 63 người ở Cinema; mức giữa đặt trần 32. Thuộc tính `Act` trên thân cho biết người đó đang làm gì |
| Nhả khóa cơ khí | `HangarRelease` | Cáp có độ võng rút lần lượt, chốt, nắp, kẹp, thanh giữ rơi tới sàn, nảy, trượt rồi nằm lại. Không món nào biến mất |
| Phi công mới | `PilotActor`, `PilotMoves`, `tools/pilot_*.py` | Mẫu dựng mới bằng Blender, có xương ngón tay, bốn màu đồ lái |
| Buồng lái | `CockpitSet`, `CockpitLive` | Ba lớp trước, giữa, sau; tay đặt đúng cần; rung và nghiêng theo cú chạm máy chủ báo; không chặn phím |
| Máy ảnh tránh tường | `CameraClear` | Lưng dựa nhà thì ống kính lướt sang vai kia hoặc lên cao; hết chỗ thì khối nhà mờ đi, ống kính vẫn cách robot ít nhất 23 studs |
| Kết trận, về khoang | `Finale`, `HangarLive`, `RepairPlan` | Bỏ qua được mọi lúc |

## `CameraClear` cần gì từ thế giới
Thư mục bản đồ nằm trong `workspace`, tên bắt đầu bằng `World_` hoặc `Bến 07`. Nó xét khối đặc có ít nhất hai chiều từ 7 studs và đỉnh cao hơn 11 studs, cộng nhà của `CitySimulation` và địa hình đá. Khối có `Transparency` từ 0,6 trở lên được coi là nhìn xuyên qua. Khối che robot được làm mờ bằng `LocalTransparencyModifier` của riêng máy khách đó; mã khác không nên dùng thuộc tính này trên nhà của bản đồ.

## Phim đã quay
Thư mục `build/films060/`, 17 tệp `.mp4`, 30 khung mỗi giây, có phụ đề tiếng Việt. Git bỏ qua thư mục này. Tất cả quay trong **Roblox Studio Play**, không có cảnh render Blender. Tôi đã mở từng phim để xem.

| Phim | Cách dàn cảnh |
|---|---|
| 01 Hangar, 02 Công nhân, 03 Nhả khóa, 04 Phi công | Vòng chơi thật, máy quay thử nghiệm |
| 05 Buồng lái hai người | Hai phi công do kịch bản thử điều khiển, **không phải hai người chơi thật** |
| 06 Phản ứng trúng đòn, 07 Ngã theo hướng, 08 Mất tay, 09 Đánh một tay, 10 Gãy gối, 11 Kaiju đứt phần, 12 AI thích nghi, 13 Ghì và phản đòn | Đòn gọi bằng lệnh QA để đúng tình huống; máy chủ vẫn tính sát thương |
| 14 Đi dưới biển, 15 Đánh dưới biển | Bản đồ Hạ Long, lệnh QA |
| 16 Sửa theo hư hại | Gipsy, tay trái và lõi lò |
| 17 Trọn vòng | 131 giây: khoang, nhả khóa, trận, thắng, báo cáo, về, sửa |

## Giới hạn nhìn thấy được
- Một vài chỗ làm việc của công nhân còn tối.
- Otachi ở mức chi tiết thấp có mảng tối ở cánh; Gipsy ở mức thấp hở nhỏ ở bàn chân.
- HUD trận che phần dưới robot ở cửa sổ nhỏ.
