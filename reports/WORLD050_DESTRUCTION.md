# BÁO CÁO HỆ THỐNG PHÁ HỦY THÀNH PHỐ — WORLD050 (NHÓM F: F01–F10)

## 1. Kiến trúc 6 module độc lập (Zero xung đột Claude/Codex)
- `src/client/StructuralState.luau`: Thuần Luau (`luau-analyze` PASS 0 lỗi), máy trạng thái 6 cấp (`0=Intact`, `1=Light`, `2=Moderate`, `3=Heavy`, `4=PartialCollapse`, `5=Collapsed`), lưu lịch sử phá hủy trong trận (`history`) và tính `%` thiệt hại toàn thành phố (`summary()`).
- `src/client/FractureLibrary.luau`: Hồ sơ pre-fractured theo cấp độ cho công trình cao tầng (`building`) và vật thể đường phố/cảng (`container`, `prop`: độ sụt, góc nghiêng, tỷ lệ kính vỡ, lộ khung thép, lượng mảnh vụn & khói).
- `src/client/DebrisPool.luau`: Object Pooling cố định **54 Part** (`40` mảnh vụn + `14` đám khói bụi) tạo 1 lần duy nhất → **0 runtime `Instance.new`**, không dùng Physics solver nặng, giới hạn trần theo preset (`Cinema=40/14`, `Balanced=22/8`, `Lite=8/3`).
- `src/client/DestructionLOD.luau`: Tách 3 mức `Full` / `Simplified` / `Minimal` theo khoảng cách camera và preset đồ họa.
- `src/client/BuildingDamage.luau`: Lưu ảnh gốc (`origCF`, `origSize`, `origColor`, `origTrans`) để `ResetDestruction()` khôi phục chính xác 100% nguyên bản khi Rematch.
- `src/client/DestructionController.luau`: Bộ điều phối chính cung cấp API trình diễn chuẩn cho Codex/Claude (không tự quyết định sát thương gameplay server):
  - `ApplyImpact(position, direction, strength, radius, camPos?, preset?)`
  - `SetBuildingDamage(id, level, camPos?, preset?)`
  - `CollapseBuilding(id, camPos?, preset?)`
  - `ResetDestruction()`
  - `GetCityDamageReport()`

## 2. Trạng thái kiểm thử
- `luau-analyze` + `luau-compile`: **PASS** (0 lỗi).
- Tích hợp kiểm thử 50 lần `ResetDestruction()` liên tiếp & tổ hợp hư hại trong `tests/world_matrix050.luau` và sandbox riêng `build/QA_Destruction.rbxlx` (GĐ6 & GĐ8).
