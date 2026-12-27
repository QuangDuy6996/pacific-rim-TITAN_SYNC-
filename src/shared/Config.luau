--!strict
local C: any = {}
C.frames = {
    {
        name = "VANGUARD  /  MK I",
        hp = 520,
        speed = 30,
        power = 1,
        armor = 1,
        color = 0x18cfc9,
        gun = "PLASMA",
        mass = 10,
    },
    {
        name = "STRIKER  /  MK III",
        hp = 390,
        speed = 39,
        power = 1.18,
        armor = 1.1,
        color = 0xff6949,
        gun = "ARC",
        mass = 9,
    },
    {
        name = "BASTION  /  MK IV",
        hp = 670,
        speed = 23,
        power = 0.93,
        armor = 0.85,
        color = 0xffbe4e,
        gun = "MISSILE",
        mass = 12,
    },
    {
        name = "MERIDIAN  /  MK V",
        hp = 420,
        speed = 25,
        power = 0.89,
        armor = 1,
        color = 0x91bbff,
        gun = "RAIL",
        mass = 11,
    },
    {
        name = "HALO  /  MK VI",
        hp = 475,
        speed = 31,
        power = 0.88,
        armor = 0.95,
        color = 0x92f275,
        gun = "PULSE",
        mass = 10,
    },
    {
        name = "ANCHOR  /  MK VII",
        hp = 560,
        speed = 27,
        power = 0.92,
        armor = 1,
        color = 0xc896ff,
        gun = "TETHER",
        mass = 11,
    },
}
C.serial = { 1, 3, 4, 5, 6, 7 }
C.perk = {
    "Cân bằng • Plasma",
    "Tốc chiến • Song đao",
    "Chống chịu • Khiên tên lửa",
    "Pháo kích • Tầm xa +35%",
    "Hỗ trợ • Hồi phục lan",
    "Khống chế • Ghìm lâu hơn",
}
C.roles = { "Assault", "Defensive", "Tactical", "Technical" }
C.slots = {
    { "Pháo", "Xuyên", "Tản xạ" },
    { "Phụ", "Móc", "Chấn động" },
    { "Thủ", "Khiên", "Phản lực" },
    { "Cơ động", "Lướt", "Neo" },
    { "Lò", "Lạnh", "Pin" },
    { "Hỗ trợ", "Sửa", "Radar" },
}
C.cost = { 2, 1, 2, 1, 1, 1 }
C.modes = {
    "Cảng Đêm",
    "Elimination",
    "Defense",
    "Rescue",
    "Escort",
    "Survival",
    "Hunt",
    "Containment",
    "Tập phản đòn",
}
C.info = {
    "Bảo vệ cảng • Chọn nguồn điện • Hạ Leviathan",
    "Diệt toàn bộ mục tiêu trước khi hết giờ",
    "Giữ lõi trên 35% đến hết trận",
    "Đến các vòng cứu hộ màu lục trước khi hạ boss",
    "Theo sát đoàn xe đến cửa thoát",
    "Trụ vững cho tới khi tiếp viện đến",
    "Phá giáp 3 lần và hạ boss",
    "Giữ quái xa lõi để tránh vỡ đê",
    "Q đỡ đúng nhịp • T đổi tốc độ • Không thưởng",
}
C.foes = {
    { name = "RAZORBACK", hp = 570, speed = 19, damage = 37, color = 0xff8253 },
    { name = "VENOMJAW", hp = 710, speed = 16, damage = 32, color = 0xb6fc4d },
    { name = "LEVIATHAN", hp = 3400, speed = 14, damage = 56, color = 0xff487e },
}
C.left = { Guard = true, Dash = true, Left = true, Pin = true }
C.right = { Right = true, Gun = true, Pull = true, Finish = true, Target = true }
C.pings = { "Đỡ!", "Ghìm!", "Nhắm lõi!", "Xả nhiệt!", "Rút lui!", "Cứu hộ!" }
C.combos = { "Pin & Execute", "Shield Break", "Counter Launch", "Aerial Punisher", "Reactor Burst" }
C.parts = { "Ngực", "Chân", "Đuôi" }
C.tune = {
    step = 1 / 30,
    energy = 100,
    hot = 100,
    warn = 80,
    dash = 20,
    gun = 30,
    gunHeat = 24,
    punchHeat = 6,
    cooling = 9,
    recharge = 12,
    vent = 35,
    overdrive = 8,
    critical = 6,
    emergencyWindow = 3,
    emergencyHold = 0.5,
    emergencyRetry = 20,
    lock = 3,
    vote = 12,
    seat = 90,
    rescue = 15,
    hpScale = 1.9,
    limit = 900,
    stages = { 2, 2, 1, 2, 1 },
}
function C.costOf(kit: number): number
    local mass = 6
    for i, v in ipairs(C.cost) do
        if C.alt(kit, i) then
            mass += v
        end
    end
    return mass
end
function C.alt(kit: number, i: number): boolean
    return bit32.btest(kit, 2 ^ (i - 1))
end
return C
