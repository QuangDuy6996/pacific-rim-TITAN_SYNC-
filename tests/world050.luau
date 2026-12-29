-- Kiểm thử hợp đồng không gian, địa danh, mặt nước và 3 bài thử hình học bắt buộc cho WORLD050
-- Chạy thuần Luau: luau tests/world050.luau
local Meta = require("../src/client/WorldMeta")

local maps = Meta.list()
assert(#maps == 3, "Phải có đủ 3 chiến trường")
for _, id in ipairs(maps) do
    local spec = Meta.get(id)
    assert(spec.id == id, "Sai id: " .. tostring(id))
    assert(spec.spawn.x == 0 and spec.spawn.z == 47, id .. " lệch tọa độ spawn Battle.luau")
    assert(spec.convoyZ == 90, id .. " lệch tuyến đoàn xe Z=90")
    assert(spec.bossSpawn.x == 0 and spec.bossSpawn.z == -111, id .. " lệch tọa độ Boss Battle.luau")
    assert(#spec.markers >= 9, id .. " thiếu bảng marker cho Claude")
    -- Mọi điểm đứng spawn, đoàn xe, Boss phải thoáng collider
    local okSpawn, hitS = Meta.hasClearance(id, spec.spawn.x, spec.spawn.z, Meta.ROBOT_DIMS.footRadius)
    assert(okSpawn, id .. " spawn bị vướng collider: " .. tostring(hitS))
    local okBoss, hitB = Meta.hasClearance(id, spec.bossSpawn.x, spec.bossSpawn.z, Meta.ROBOT_DIMS.turnRadius)
    assert(okBoss, id .. " boss spawn bị vướng collider: " .. tostring(hitB))
end

-- 1. THƯỢNG HẢI: kiểm chứng 3 tín hiệu đồng thời tại điểm đoàn xe (xe, hướng quái -Z, đường né + trụ)
do
    local camX, camZ = -28, 122 -- Camera sau vai tại điểm đoàn xe
    local okConvoy, hit1 = Meta.hasLineOfSight("Shanghai", camX, camZ, 22, 90)
    assert(okConvoy, "Shanghai: mất tầm nhìn tới đoàn xe do " .. tostring(hit1))
    local okFoe, hit2 = Meta.hasLineOfSight("Shanghai", camX, camZ, 0, -40)
    assert(okFoe, "Shanghai: mất tầm nhìn hướng quái tiếp cận do " .. tostring(hit2))
    local okDodge, hit3 = Meta.hasClearance("Shanghai", -36, 86, Meta.ROBOT_DIMS.turnRadius)
    assert(okDodge, "Shanghai: thiếu đường né tại điểm đoàn xe do " .. tostring(hit3))
    local okHangarSight, hit4 = Meta.hasLineOfSight("Shanghai", 0, 152, 0, -280)
    assert(okHangarSight, "Shanghai: ngưỡng cửa Hangar bị che hướng nhìn Lục Gia Chủy bởi " .. tostring(hit4))

    local yDry, kDry = Meta.sampleSurface("Shanghai", 0, 47, false)
    assert(yDry == 0 and kDry == "dry", "Shanghai dry surface sai")
    local yFlood, kFlood = Meta.sampleSurface("Shanghai", 85, 0, true)
    assert(yFlood == 2 and kFlood == "flood_edge", "Shanghai flood_edge sai")
    local yRiver, kRiver = Meta.sampleSurface("Shanghai", 0, -200, false)
    assert(yRiver < 0 and kRiver == "open_water", "Shanghai river surface sai")
end

-- 2. NEW YORK: 3 bài thử hình học BẮT BUỘC (quay 90° góc phố, lùi sát mặt đứng, vung tay 24 studs tại giao lộ)
do
    -- Bài thử 1: Quay 90 độ qua góc phố (tại giao lộ X=0, Z=82 & góc rẽ vào phố cắt ngang X=±56, Z=82)
    local okTurnCenter, h1 = Meta.hasClearance("NewYork", 0, 82, Meta.ROBOT_DIMS.turnRadius)
    assert(okTurnCenter, "NY Bài thử 1 (quay 90° tâm giao lộ) bị vướng: " .. tostring(h1))
    local okTurnCornerW, h2 = Meta.hasClearance("NewYork", -56, 82, Meta.ROBOT_DIMS.turnRadius)
    assert(okTurnCornerW, "NY Bài thử 1 (rẽ 90° sang nhánh Tây) bị vướng: " .. tostring(h2))
    local okTurnCornerE, h3 = Meta.hasClearance("NewYork", 56, 82, Meta.ROBOT_DIMS.turnRadius)
    assert(okTurnCornerE, "NY Bài thử 1 (rẽ 90° sang nhánh Đông) bị vướng: " .. tostring(h3))

    -- Bài thử 2: Lùi sát mặt đứng (cách tường mặt đứng Tây X=-78 khoảng 12 studs -> robot ở X=-60, Z=18 vẫn xoay/thoát an toàn)
    local okBackFacade, h4 = Meta.hasClearance("NewYork", -60, 18, 12)
    assert(okBackFacade, "NY Bài thử 2 (lùi sát mặt đứng) bị ép vào: " .. tostring(h4))

    -- Bài thử 3: Vung tay hết tầm 24 studs (bán kính 24) tại giao lộ không vướng cao ốc & thấy rõ rủi ro từ 2 sườn!
    local okSwing, h5 = Meta.hasClearance("NewYork", 0, 82, Meta.ROBOT_DIMS.armReach)
    assert(okSwing, "NY Bài thử 3 (vung tay tại giao lộ) bị vướng: " .. tostring(h5))
    -- Bài thử 4 (B10): Robot quay 180 độ tại lòng phố chính (0, 20) & giao lộ (0, 82) + camera sau vai không kẹt giữa tòa nhà!
    local okTurn180A, h5b = Meta.hasClearance("NewYork", 0, 20, Meta.ROBOT_DIMS.turnRadius + 6)
    local okTurn180B, h5c = Meta.hasClearance("NewYork", 0, 82, Meta.ROBOT_DIMS.turnRadius + 6)
    assert(okTurn180A and okTurn180B, "NY Bài thử quay 180° bị vướng: " .. tostring(h5b or h5c))
    -- Bài thử 5 (B10): Đoàn xe không bị kẹt trên toàn tuyến Z=90 từ X=-86 đến X=+90
    for cx = -86, 90, 16 do
        local okCart, hc = Meta.hasClearance("NewYork", cx, 90, 6)
        assert(okCart, "NY đoàn xe bị vướng tại X=" .. tostring(cx) .. ": " .. tostring(hc))
    end
    -- Bài thử 6 (B10): Khả năng nhìn thấy Boss (0, -111) ngay từ hẻm phố hẹp (0, 120)
    local okBossSight, hbs = Meta.hasLineOfSight("NewYork", 0, 120, 0, -111)
    assert(okBossSight, "NY không nhìn thấy Boss từ đường hẹp: " .. tostring(hbs))
    local okFlankW, h6 = Meta.hasLineOfSight("NewYork", 0, 82, -118, 82)
    local okFlankE, h7 = Meta.hasLineOfSight("NewYork", 0, 82, 118, 82)
    assert(okFlankW and okFlankE, "NY giao lộ không nhìn thấy sườn Đông/Tây: " .. tostring(h6 or h7))
    local okWTC, h8 = Meta.hasLineOfSight("NewYork", 0, 108, -22, -285)
    assert(okWTC, "NY tầm nhìn One WTC dọc phố bị che bởi " .. tostring(h8))
end

-- 3. VỊNH HẠ LONG: khe đảo, điểm lộ vệt sóng Leviathan trước Boss, khớp ranh giới mặt nước |X|=70
do
    local okReveal, h1 = Meta.hasLineOfSight("HaLong", 18, 52, 0, -88)
    assert(okReveal, "HaLong: mất tầm nhìn dấu sóng Leviathan qua khe đảo do " .. tostring(h1))
    local okChannel, h2 = Meta.hasClearance("HaLong", 0, -44, Meta.ROBOT_DIMS.armReach)
    assert(okChannel, "HaLong: khe luồng giữa hai đảo quá hẹp cho robot: " .. tostring(h2))
    local okDock, h3 = Meta.hasLineOfSight("HaLong", 0, -20, 0, 144)
    assert(okDock, "HaLong: mất tầm nhìn đường về bến nổi do " .. tostring(h3))

    local yDock, kDock = Meta.sampleSurface("HaLong", 0, 140, false)
    assert(yDock == 1 and kDock == "wet_dock", "HaLong bến nổi surface sai")
    local yChan, kChan = Meta.sampleSurface("HaLong", 0, 20, false)
    assert(yChan == 0 and kChan == "channel", "HaLong luồng nông surface sai")
    local yOpen, kOpen = Meta.sampleSurface("HaLong", 75, 0, false)
    assert(yOpen == 0 and kOpen == "open_water", "HaLong biên nước sâu |X|>=70 sai")
end

print("PASS world050: 3 maps, 27 markers, NYC 3-geometry checks, Shanghai 3-signal LOS, HaLong wave-reveal LOS & surfaces")
