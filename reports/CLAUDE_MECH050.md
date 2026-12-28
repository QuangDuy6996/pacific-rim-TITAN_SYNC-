# TS01 • chuyển động và place QA • 29/12/2026
Nhánh qa/claude-mech050, gốc bd582a5. Chưa merge, chưa push, chưa upload gì.

## Mở xem
- art/renders_050/TS01_050_side.mp4: camera ngang đứng yên, vạch đỏ là chỗ chân đặt xuống.
- art/renders_050/TS01_050_play.mp4: camera người chơi. Trụ xám đứng thay cho quái.
- build/TS01QA050.rbxlx: mở bằng Studio, nhấn Play, chờ khoảng 5 giây để dựng mesh, Enter để xuất kích.
  WASD đi, Q đỡ, chuột trái đấm. TS01 là khung Vanguard / MK I. Place không nằm trong Git, tạo lại bằng tools/mech_place050.py.

## Đã sửa
| Việc | Trước | Sau | Đo ở đâu |
|---|---|---|---|
| Tay phải vươn xa nhất so với lúc server tính trúng | trễ 0,28 s | lệch 0,017 s | mô phỏng |
| Thân trên đã xoay khi trúng | 2,3 độ | 28,6 độ | mô phỏng |
| Chân hãm phải lùi lại sau khi dừng | hơn 4 stud | tối đa 0,46 stud qua 12 điểm dừng | mô phỏng |
| Chân trụ trôi khi đế phẳng | 0,022 stud | 0,022 stud | mô phỏng |
| Lớp mưa trong Port.luau gán sai kiểu, client dừng ở bến | không vào được sảnh | vào trận bình thường | Studio |

tests/rc_strike050.luau giữ hai lỗi chuyển động, và báo lỗi khi chạy trên mã cũ. rc_stage kiểm thêm kiểu của ParticleEmitter, Beam, Trail.

## Studio, một máy, Solo
Đủ 61 phần, 14.682 tam giác, dựng 4,8 s. Đi, đỡ, đấm bằng phím và chuột: Razorback 570 còn 542 HP. HUD báo 60 FPS trên máy này.
Chưa thử trong Studio: Dual, Reactor, Boss, rematch, replay, rejoin, mobile, dốc và mép nước, camera sát tường.

## Ba video tham khảo
| Clip | Đoạn | Quan sát | Áp dụng |
|---|---|---|---|
| 1798440432199 | 10,2–14,6 s | thân nghiêng theo nhịp chừng 2,2 s, chân bị che | chưa áp dụng |
| 1798440432239 | 0–7,6 s | mỗi bước 1,3–1,4 s, chân trụ nằm yên 45–50 khung | chân hãm giữ nguyên chỗ; nhịp bước chưa chậm được vì tốc độ do server đặt |
| 1798439988581 | 2,8–8,9 s | camera đi dọc thân, đèn nhỏ và cửa sổ cho thấy tỷ lệ | để dành cho cảnh vào trận |

## Gói Pacific Rim
- Gói 1.2 không có giấy phép hay README. Gói cũ ghi CC-BY-4.0 cho tệp, nhưng thiết kế robot thuộc hãng phim.
- Vì vậy không làm video hay bản game của Gipsy Danger và Striker Eureka. Chuyển động và place QA dùng TS01.
- Kính của Gipsy hiển thị đúng. Visor2.bmp thiếu nhưng không mặt nào dùng nó.
- Đã chuyển thử Gipsy sang dạng nhẹ; ngực, cẳng tay, mào đầu bị bake đen; dừng ở đó. Tất cả nằm trong assets_local, ngoài Git.

## Còn thấy bằng mắt
- TS01 vẫn dáng hộp, vai chưa có cơ cấu đỡ rõ, sơn và kim loại còn giống nhau.
- Bước đi nhanh hơn video tham khảo.
- HUD che một phần chân ở cửa sổ nhỏ.

## Việc kế tiếp
Sửa dáng, vai và vật liệu TS01 theo thiết kế riêng, làm LOD, xoay 90 độ, trúng đòn, cảnh vào trận 10–15 giây có Skip, danh mục Jaeger, rồi các mục Studio chưa thử.
