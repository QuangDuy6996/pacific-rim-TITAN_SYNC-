# TITAN SYNC 0.6.0 • Hư hại, bộ phận đứt và sửa chữa

## Robot
- Sổ hư hại 24 bộ phận ở máy chủ (`BattleDamage.luau`), ghi từ cùng dòng va chạm với hình ảnh nên vết xước nằm đúng chỗ bị đánh.
- `MechDamage`, `MechWounds`: tấm giáp cong, bong, rơi; dây, tia lửa, khói. `LimbDrop`: tay đứt rơi theo trọng lực, mặt cắt kín có xương máy bên trong (`tools/mech_cut060.py` cắt sẵn trong Blender).
- Mẫu cắt nằm trong `assets_local/`, không vào Git.

## Kaiju
- `KaijuWounds`: vết thương tại điểm chạm, dịch xanh lơ và lục cách điệu. Thuộc tính `Fluid` (0 tới 1) của người chơi giảm hoặc tắt dịch.
- Đuôi và chi trước đứt rời, mặt cắt kín.

## Trở về và sửa
1. Máy chủ chụp `BattleDamageSnapshot` trước khi xóa trận; thêm trường `LostLimb`.
2. `D.jobs` xếp việc; tay mất thành một việc `Work = "Limb"` đứng đầu.
3. Khoang diễn đúng việc: cẩu tay mới vào ổ vai; rút lõi lò; bung kiếm; mở nòng plasma; hàn tấm; làm sạch.
4. Cuối cùng máy thử đúng phần vừa sửa. Bấm hoàn tất lúc nào cũng được, tối đa 45 giây, không tốn gì.

## Đã kiểm
`repair060` và `hangar060` đạt trên bốn robot (mô phỏng). Studio Play: Gipsy (tay trái, lõi lò, tấm ngực, kiếm, nòng plasma); Striker, Atlas, Hunter (tay phải, lõi lò, tấm ngực, làm mát, thử máy).

## Chưa làm, chưa thử
- Atlas: có lúc một cột của khoang che nửa màn hình khi ráp tay.
- Bản mẫu riêng cho từng mức `Scratched` tới `Critical` trong Blender: hiện mức hư được tạo bằng dịch, xoay tấm giáp, vết dán và hiệu ứng, không phải lưới riêng.
