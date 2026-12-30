# Alpha 0.7.0 • Phi công và bệ chân

Người làm: Claude, nhánh `qa/claude-master060`. Mẫu quay tham khảo: `1798594567650…mp4`, giây 2,0 đến 4,0. Chỉ xem cách máy chuyển động, hình dựng mới hoàn toàn.

## Bệ chân riêng cho từng chân
- Dựng bằng Blender (`tools/footrig060.py`): mỗi bệ 6.390 tam giác, hố máy bên dưới 3.684 tam giác. Có bệ gót, bệ mũi, khớp tròn, càng kép, thanh truyền, piston trượt, dây mềm, đèn báo tải.
- `src/client/FootRig.luau` giải khớp theo bàn chân thật của phi công, nên bệ luôn bám ủng. `FootRigMesh.luau` là dữ liệu hình, `MeshKnit.luau` ráp mesh (tách từ `WorkerBody`).
- Có cách chạy riêng cho đi, chạy, lùi, đổi hướng, lướt, dừng gấp, đấm, đỡ, trúng đòn, ngã, đứng dậy, gãy gối.
- Cảnh khởi động có góc quay cận chân.

## Khuôn mặt và mũ
- Dựng bằng Blender (`tools/face070.py`), hình gốc, 9.912 tam giác. Xương hàm, mí, mắt, mày. Bốn kiểu mặt pha từ bốn mặt nạ màu nên không phải tải ảnh lên.
- `src/client/PilotFace.luau`: kính mũ tối cho tới khi mặt nạp xong. Hết bộ nhớ mesh thì giữ kính tối. Vệt sáng trên kính đặt theo luật phản chiếu gương.
- Mẫu phi công tải về có kính liền khối. `tools/pilot_visor070.py` cắt 1.398 tam giác kính trong bản sao, bản gốc giữ ở `lod0_closed.bin`.
- Động tác mới: nhìn bảng, kiểm tra thiết bị, ghì khi máy ngã, ngồi lại khi máy đứng dậy.

## Buồng lái
- Hai cột thiết bị, bảng trạng thái 14 bộ phận, ba đồng hồ kim. Màu lấy từ `m.dmg` và `m.lost` của máy chủ.
- Đèn và mặt phi công sáng lên đúng lúc bắn. Buồng lái có tối đa 475 phần lúc chơi.

## Đã kiểm
| Bài | Kết quả |
|---|---|
| `footrig060` | 712.856/712.856. Ủng trượt trên bệ 0,00 mm, bàn đạp nhanh nhất 4,4 m/giây, nén khi tiếp đất 47 mm |
| `pilot060` | 3.481.487/3.481.487 |
| `cockpit060` | 128.412/128.412 |
| `face070` | 46.317/46.317 |
| `finale050` | 95.064/95.064. Lần đầu trượt vì buồng lái có 530 phần, giới hạn 520. Đã bớt đèn phụ của bệ, không sửa bài kiểm |

Studio Play (Roblox, không phải Blender): đã xem bệ chân chạy đúng nhịp với robot đang đi, quay từ góc cận chân.

## Chưa có
- Dual với hai người thật, điện thoại.
- Xem khuôn mặt, kính mũ và bảng trạng thái trong Studio. Studio đang đòi cập nhật.
