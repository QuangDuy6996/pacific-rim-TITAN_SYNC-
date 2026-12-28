--!strict
-- Unit test thuần Luau cho AnimMath.luau (IK 2 đoạn, khóa chân, giảm chấn, 4 pha đòn đánh, trauma camera, LOD).
local M = require("../src/client/AnimMath")

-- 1. Kiểm tra profile nặng / nhẹ của 6 khung máy
local vanguard = M.profile(1)
local striker = M.profile(2)
local bastion = M.profile(3)
assert(striker.mass < vanguard.mass and vanguard.mass < bastion.mass, "Mass ordering Striker < Vanguard < Bastion")
assert(striker.strideLen > bastion.strideLen, "Light mech should have longer stride")
assert(bastion.dipDepth > striker.dipDepth, "Heavy mech should have deeper landing dip")
assert(striker.torsoLag > bastion.torsoLag, "Light mech torso tracks faster than heavy mech")

-- 2. Kiểm tra IK chân 2 đoạn: khoảng cách chuẩn, co cực đại, giãn quá tầm và trùng điểm
local function assertFinite(x: number, label: string)
    assert(x == x and math.abs(x) < 1e6, "Non-finite value: " .. label)
end

local ky, kz, hp, sp = M.solveLeg2D(12, 0, 0, 0, 6.4, 6.4)
assertFinite(ky, "ky")
assertFinite(kz, "kz")
assertFinite(hp, "hp")
assertFinite(sp, "sp")
assert(kz < 0, "Knee must bend forward toward -Z")

-- Khoảng cách vượt tầm (duỗi hết cỡ) không được trả NaN
local ky2, kz2, hp2, sp2 = M.solveLeg2D(12, 0, -20, 0, 6.4, 6.4)
assertFinite(ky2, "stretch ky")
assertFinite(kz2, "stretch kz")
assertFinite(hp2, "stretch hp")
assertFinite(sp2, "stretch sp")

-- Khoảng cách bằng 0 (co hết cỡ) không được trả NaN
local ky3, kz3, hp3, sp3 = M.solveLeg2D(5, 2, 5, 2, 6.4, 6.4)
assertFinite(ky3, "zero ky")
assertFinite(kz3, "zero kz")
assertFinite(hp3, "zero hp")
assertFinite(sp3, "zero sp")

-- Kiểm tra chiều dài đoạn đùi xấp xỉ upperLen
local dUpper = math.sqrt((ky - 12) ^ 2 + (kz - 0) ^ 2)
assert(math.abs(dUpper - 6.4) < 0.05, "Upper leg bone length mismatch")

-- 3. Kiểm tra giảm chấn cơ khí hội tụ về đích ổn định
local spr = M.springNew(0)
for _ = 1, 120 do
    M.springStep(spr, 10, 95, 14, 1 / 60)
end
assert(math.abs(spr.value - 10) < 0.05, "Spring should converge to target")
assert(math.abs(spr.velocity) < 0.2, "Spring velocity should settle")

-- 4. Kiểm tra khóa bàn chân (foot planting) khi trụ lực và nhấc chân khi vung
local foot: M.FootState = { planted = false, lockX = 0, lockZ = 0, groundY = 0, blend = 0 }
-- Pha trụ (side = -1, stepPhase = 0 => cos = 1 => side*cos = -1 < 0 => stance)
local fx1, fz1, lift1, pl1 = M.updateFootLock(foot, -1, 0, 0.8, 0, 0, 0, -1, 1, 0, 2.6, 4.2, 2.0, false, 1 / 60)
assert(pl1 and lift1 == 0, "Stance foot must be planted with zero lift")
-- Thân di chuyển nhẹ 1 stud trong khi chân vẫn ở pha trụ -> chân giữ nguyên điểm khóa!
local fx2, fz2, lift2, pl2 = M.updateFootLock(foot, -1, 0.05, 0.8, 0, -1.0, 0, -1, 1, 0, 2.6, 4.2, 2.0, false, 1 / 60)
assert(pl2 and lift2 == 0, "Foot remains planted during stance")
assert(math.abs(fx2 - fx1) < 0.001 and math.abs(fz2 - fz1) < 0.001, "Planted foot must not slide")
-- Pha vung (side = -1, stepPhase = pi => cos = -1 => side*cos = +1 > 0 => swing)
local _, _, lift3, pl3 = M.updateFootLock(foot, -1, math.pi, 0.8, 0, -2.0, 0, -1, 1, 0, 2.6, 4.2, 2.0, false, 1 / 60)
assert(not pl3 and lift3 > 1.0, "Swinging foot must lift off ground")
-- Tư thế ghìm/chịu lực (braced = true) luôn khóa chân xuống đất
local _, _, lift4, pl4 = M.updateFootLock(foot, -1, math.pi, 0.8, 0, -2.0, 0, -1, 1, 0, 2.6, 4.2, 2.0, true, 1 / 60)
assert(pl4 and lift4 == 0, "Braced mech must plant feet")

-- 5. Kiểm tra đường cong hoạt ảnh chiến đấu 4 pha (xoay hông trước vai, khớp thời điểm tiếp xúc whenAt, độ giật & hồi thế)
local p1 = M.strikeCurve("Right", 10.15, 10.0, 10.45, 11.06, 1.0)
assert(p1.phase == 1 and p1.extension < 0 and p1.weightDrop > 0, "Phase 1 anticipation pulls back and drops weight")
local p2Early = M.strikeCurve("Right", 10.33, 10.0, 10.45, 11.06, 1.0)
local hipProgress = (p2Early.hipLead - (-0.18)) / (0.42 - (-0.18))
local torsoProgress = (p2Early.torsoTwist - (-0.34)) / (0.54 - (-0.34))
assert(p2Early.phase == 2 and hipProgress > torsoProgress, "Pelvis hipLead must lead Torso twist in Phase 2")
local pImpact = M.strikeCurve("Right", 10.449, 10.0, 10.45, 11.06, 1.0)
assert(pImpact.phase == 2 and pImpact.extension > 1.03, "Strike must reach peak extension right at server hit timestamp whenAt")
local p2 = M.strikeCurve("Right", 10.40, 10.0, 10.45, 11.06, 1.0)
assert(p2.phase == 2 and p2.extension > 0.5 and p2.hipLead > 0, "Phase 2 impact drives forward with hip lead")
local p3 = M.strikeCurve("Right", 10.52, 10.0, 10.45, 11.06, 1.0)
assert(p3.phase == 3 and p3.extension > 0.7, "Phase 3 follow-through holds heavy extension")
local p4 = M.strikeCurve("Right", 10.85, 10.0, 10.45, 11.06, 1.0)
assert(p4.phase == 4 and p4.extension < p3.extension and p4.extension > 0, "Phase 4 recovery returns smoothly")
local pEnd = M.strikeCurve("Right", 11.20, 10.0, 10.45, 11.06, 1.0)
assert(pEnd.phase == 0 and pEnd.extension == 0, "Idle after recovery")

-- Pháo Gun có giật lùi sau thời điểm bắn
local gPost = M.strikeCurve("Gun", 5.30, 5.0, 5.23, 5.84, 1.0)
assert(gPost.phase == 3 and gPost.recoil > 0.2, "Gun must have post-fire recoil")

-- 6. Kiểm tra rung camera có giới hạn & tắt hoàn toàn khi disabled
local tr = M.traumaNew()
M.traumaAdd(tr, 2.5)
assert(tr.trauma == 1, "Trauma clamped to 1")
local ox, oy, roll = M.traumaStep(tr, 0.016, false)
assert(math.abs(ox) <= 1.2 and math.abs(oy) <= 1.2 and math.abs(roll) <= 0.025, "Camera shake within safe anti-nausea caps")
-- Tắt rung phải trả về 0 tuyệt đối
M.traumaAdd(tr, 1.0)
local dx, dy, dr = M.traumaStep(tr, 0.016, true)
assert(dx == 0 and dy == 0 and dr == 0 and tr.trauma == 0, "Disabled camera shake must be strictly zero")

-- 7. Kiểm tra phân bậc LOD
assert(M.lodTier(40, false, true) == 0, "Near cinema is LOD 0")
assert(M.lodTier(140, false, false) == 1, "Mid distance is LOD 1")
assert(M.lodTier(220, false, false) == 2, "Far distance is LOD 2")
assert(M.lodTier(20, true, true) == 2, "Lite mode forces LOD 2")

-- 8. Kiểm tra hệ cơ sở tọa độ yawBasis khớp CFrame.Angles(0, -yaw, 0)
local fx0, fz0, rx0, rz0 = M.yawBasis(0)
assert(math.abs(fx0) < 1e-5 and math.abs(fz0 + 1) < 1e-5, "yaw=0 forward is (0,-1)")
assert(math.abs(rx0 - 1) < 1e-5 and math.abs(rz0) < 1e-5, "yaw=0 right is (1,0)")
local fx90, fz90, rx90, rz90 = M.yawBasis(math.pi / 2)
assert(math.abs(fx90 - 1) < 1e-5 and math.abs(fz90) < 1e-5, "yaw=+90 forward is (+1,0)")
assert(math.abs(rx90) < 1e-5 and math.abs(rz90 - 1) < 1e-5, "yaw=+90 right is (0,+1)")

-- 9. Kiểm tra Striker double-cut bladeEchoCurve (đồng bộ C.arms[2].delay = 0.14s)
assert(M.bladeEchoCurve(10.0, 0, 0.14) == 0, "Zero when trigger timestamp is 0")
assert(M.bladeEchoCurve(9.9, 10.0, 0.14) == 0, "Zero before hit timestamp")
local bPeak = M.bladeEchoCurve(10.14, 10.0, 0.14)
assert(bPeak > 0.9, "Second cut must peak at when + delay (0.14s)")
assert(M.bladeEchoCurve(10.40, 10.0, 0.14) == 0, "Zero after follow-through ends")

-- 9b. Kiểm tra gaitSample (nhấc gót, mũi chân, nghiêng hông nặng/nhẹ, vung tay ngược chân)
local hl0, tp0, hr0, as0 = M.gaitSample(1.2, 0, 1.0)
assert(hl0 == 0 and tp0 == 0 and hr0 == 0 and as0 == 0, "Idle gaitSample must be zero")
local _, _, hrHeavy, asHeavy = M.gaitSample(math.pi / 2, 0.9, 1.35)
local _, _, hrLight, asLight = M.gaitSample(math.pi / 2, 0.9, 0.80)
assert(math.abs(hrHeavy) > math.abs(hrLight), "Heavy mech shifts hip roll deeper than light mech")
assert(math.abs(asLight) > math.abs(asHeavy), "Light mech swings arms more agilely than heavy mech")
assert(hrHeavy * asHeavy > 0, "Hip roll and counter-arm swing keep consistent gait phase")

-- 10. Kiểm tra phân bậc LOD có vùng trễ (hysteresis ±12 studs, chống nhấp nháy ranh giới)
assert(M.lodTierHysteresis(100, 0, false, false) == 0, "Deadband keeps LOD 0 at 100 (< 95+12)")
assert(M.lodTierHysteresis(108, 0, false, false) == 1, "Crosses to LOD 1 above 95+12")
assert(M.lodTierHysteresis(90, 1, false, false) == 1, "Deadband keeps LOD 1 at 90 (> 95-12)")
assert(M.lodTierHysteresis(80, 1, false, false) == 0, "Returns to LOD 0 below 95-12")
assert(M.lodTierHysteresis(192, 1, false, false) == 1, "Deadband keeps LOD 1 at 192 (< 185+12)")
assert(M.lodTierHysteresis(200, 1, false, false) == 2, "Crosses to LOD 2 above 185+12")
assert(M.lodTierHysteresis(178, 2, false, false) == 2, "Deadband keeps LOD 2 at 178 (> 185-12)")
assert(M.lodTierHysteresis(170, 2, false, false) == 1, "Returns to LOD 1 below 185-12")
assert(M.lodTierHysteresis(118, 0, false, true) == 0, "Local mech keeps LOD 0 at 118 (< 110+12)")
assert(M.lodTierHysteresis(125, 0, false, true) == 1, "Local mech enters LOD 1 above 110+12")
assert(M.lodTierHysteresis(10, 0, true, true) == 2, "Lite mode always forces LOD 2")

-- 11. Kiểm tra an toàn giá trị biên khắc nghiệt (NaN, +-Infinity, dt lớn / dt âm)
local nan = 0 / 0
local inf = math.huge
assert(M.clamp(nan, -5, 5) == -5, "clamp(NaN) returns lo safely")
assert(M.clamp(inf, -5, 5) == 5, "clamp(+inf) returns hi safely")
assert(M.clamp(-inf, -5, 5) == -5, "clamp(-inf) returns lo safely")

local sEdge = M.springNew(0)
assertFinite(M.springStep(sEdge, 10, 95, 14, 5.0), "springStep huge dt=5.0")
assertFinite(M.springStep(sEdge, 10, 95, 14, -1.0), "springStep negative dt=-1")
assertFinite(M.springStep(sEdge, 10, 95, 14, 0), "springStep zero dt=0")

local kyInf, kzInf, hpInf, spInf = M.solveLeg2D(12, 0, -1000, 1000, 6.4, 6.4)
assertFinite(kyInf, "extreme reach ky")
assertFinite(kzInf, "extreme reach kz")
assertFinite(hpInf, "extreme reach hp")
assertFinite(spInf, "extreme reach sp")

local trEdge = M.traumaNew()
M.traumaAdd(trEdge, inf)
assertFinite(trEdge.trauma, "traumaAdd(+inf) clamped finite")
local tx, ty, trol = M.traumaStep(trEdge, 5.0, false)
assertFinite(tx, "trauma huge dt x")
assertFinite(ty, "trauma huge dt y")
assertFinite(trol, "trauma huge dt roll")
assert(M.lodTierHysteresis(nan, 1, false, false) == 2, "NaN distance degrades safely to LOD 2")
assert(M.lodTierHysteresis(inf, 0, false, false) == 2, "Infinite distance degrades safely to LOD 2")

print("PASS anim_fx: AnimMath (IK2D, footLock, spring, 4-phase strike, bladeEcho, trauma cap, LOD hysteresis, yawBasis, edge-case guards)")

for _, side in {-1, 1} do
    for _, phase in {math.pi/2, 3*math.pi/2} do
        local f = { planted=false, lockX=0, lockZ=0, groundY=0, blend=0 }
        local _, z = M.updateFootLock(f, side, phase, 1, 0, 0, 0, -1, 1, 0, 2.58, 4, 2, false, 1/60)
        assert(math.abs(z + M.forwardStride(side,phase,1)*4) < .001)
    end
end
