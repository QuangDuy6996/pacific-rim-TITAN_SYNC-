# Alpha 0.7.0 • Phi công và bệ chân

Người làm: Claude, nhánh `qa/claude-master060`. Mẫu quay tham khảo: `1798594567650…mp4`, giây 2,0 đến 4,0. Chỉ xem cách máy chuyển động, hình dựng mới hoàn toàn.

## Bệ chân riêng cho từng chân
- Dựng bằng Blender (`tools/footrig060.py`): mỗi bệ 6.390 tam giác, hố máy bên dưới 3.684 tam giác. Có bệ gót, bệ mũi, khớp tròn, càng kép, thanh truyền, piston trượt, dây mềm, đèn báo tải.
- `src/client/FootRig.luau` giải khớp theo bàn chân thật của phi công, nên bệ luôn bám ủng. `FootRigMesh.luau` là dữ liệu hình, `MeshKnit.luau` ráp mesh (tách từ `WorkerBody`).
- Có cách chạy riêng cho đi, chạy, lùi, đổi hướng, lướt, dừng gấp, đấm, đỡ, trúng đòn, ngã, đứng dậy, gãy gối.
- Cảnh khởi động có góc quay cận chân.

## Đã kiểm
| Bài | Kết quả |
|---|---|
| `footrig060` | 676.056/676.056. Ủng trượt trên bệ 0,00 mm, bàn đạp nhanh nhất 4,4 m/giây, nén khi tiếp đất 47 mm |
| `pilot060` | 2.667.119/2.667.119 |
| `cockpit060` | 117.508/117.508 |
| `finale050` | 95.064/95.064. Lần đầu trượt vì buồng lái có 530 phần, giới hạn 520. Đã bớt đèn phụ của bệ, không sửa bài kiểm |

Studio Play (Roblox, không phải Blender): đã xem bệ chân chạy đúng nhịp với robot đang đi, quay từ góc cận chân.

## Chưa có
- Dual với hai người thật, điện thoại.
- Phần 4 của chỉ thị 0.7.0 (mặt, mũ, đồng hồ, bảng hư hại) làm ở mốc sau.
