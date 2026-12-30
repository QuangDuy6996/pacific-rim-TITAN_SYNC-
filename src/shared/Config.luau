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
    "Tốc chiến • Song đao chém đôi",
    "Chống chịu • Đỡ để nạp tên lửa",
    "Pháo kích • Tầm xa +35%",
    "Hỗ trợ • Hồi phục lan",
    "Khống chế • Ghìm lâu hơn",
}
-- Signature weapons. Frames without an entry use fists and a beam.
-- blades: every punch cuts twice, but only broken armour takes the second cut in full.
-- missiles: the gun fires homing-free missiles that land late. Heavy blocks load extra ones.
C.arms = {
    [2] = { blades = true, punch = 0.76, plate = 0.85, echo = 0.4, glance = 0.4, delay = 0.14 },
    [3] = { missiles = true, speed = 230, least = 0.2, most = 0.6, radius = 20, base = 0.88, extra = 0.32, load = 3 },
} :: { [number]: any }
C.roles = { "Assault", "Defensive", "Tactical", "Technical" }
-- Every specialisation buys its active skill with a drawback (MASTER_PROMPT 06).
C.skills = {
    { cooldown = 24, time = 7, damage = 1.2, taken = 1.15 },
    { cooldown = 24, time = 9, damage = 0.85, taken = 0.55 },
    { cooldown = 24, time = 6, mark = 12, energy = 20 },
    { cooldown = 30, heat = 30, repair = 55 },
}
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
-- Where each mode is fought unless the pilots pick another place. The names are those of the client's WorldMeta.
C.maps = { "Shanghai", "HaLong", "NewYork" }
C.mapNames = { Shanghai = "THƯỢNG HẢI", HaLong = "HẠ LONG", NewYork = "NEW YORK" } :: { [string]: string }
C.map = { "Shanghai", "Shanghai", "HaLong", "Shanghai", "Shanghai", "NewYork", "HaLong", "Shanghai", "Shanghai" }
-- Room difficulty. Harder rooms raise the bonus ceiling only, never the item roll.
-- wind shortens telegraphs but C.windFloor always leaves time to react.
C.tiers = {
    { name = "Thường", en = "Normal", hp = 1, damage = 1, wind = 1, crisis = 1, cap = 1 },
    { name = "Khó", en = "Hard", hp = 1.15, damage = 1.35, wind = 0.92, crisis = 0.9, cap = 1.5 },
    { name = "Ác mộng", en = "Nightmare", hp = 1.3, damage = 1.75, wind = 0.85, crisis = 0.8, cap = 2 },
}
C.windFloor = 1.1
-- One optional goal, a terrain variant and a bonus ceiling (Credits) per mission.
-- side: see Battle.side. need is a minimum unless atMost is set.
-- pins: anchor pylons standing at the start. flood: both edges under water. dark: opening blackout.
C.missions = {
    { side = "saved", need = 3, text = "Cứu đủ 3 điểm sơ tán", en = "Save all 3 evacuation points", cap = 30, pins = { true, true, true, true } },
    { side = "time", need = 420, atMost = true, text = "Hoàn thành trước 07:00", en = "Finish before 07:00", cap = 40, limit = 660, pins = { true, true, true, true }, dark = 20 },
    { side = "core", need = 80, text = "Giữ lõi trên 80%", en = "Keep the core above 80%", cap = 40, pins = { false, false, true, true } },
    { side = "failed", need = 0, atMost = true, text = "Không để trạm điện hỏng", en = "Lose no power station", cap = 30, pins = { true, true, true, true }, dark = 45 },
    { side = "leaks", need = 0, atMost = true, text = "Chặn hết viện binh", en = "Stop every reinforcement", cap = 35, pins = { true, true, false, false } },
    { side = "downs", need = 0, atMost = true, text = "Không máy nào gục", en = "No chassis goes down", cap = 40, pins = { true, false, false, true }, flood = true },
    { side = "breaks", need = 6, text = "Phá 6 mảng giáp", en = "Break 6 armour plates", cap = 35, pins = { true, true, true, true }, dark = 30 },
    { side = "leak", need = 10, atMost = true, text = "Áp lực lên lõi dưới 10 giây", en = "Under 10 s of core pressure", cap = 45, pins = { false, false, true, true }, flood = true },
    { cap = 0, pins = { true, true, true, true } },
}
-- reach: start an attack inside this distance. orbit: distance kept while recovering.
-- evade: base chance to hop away from a visible melee wind-up. moves[1] works at any range.
C.foes = {
    {
        name = "RAZORBACK",
        hp = 570,
        speed = 19,
        damage = 37,
        color = 0xff8253,
        poise = 100,
        mass = 1,
        reach = 58,
        orbit = 30,
        evade = 0.22,
        moves = { "Rush", "Gore" },
    },
    {
        name = "VENOMJAW",
        tail = true,
        spare = "Gore", -- what it does when the tail is gone
        hp = 710,
        speed = 16,
        damage = 32,
        color = 0xb6fc4d,
        poise = 110,
        mass = 1.2,
        reach = 72,
        orbit = 40,
        evade = 0.28,
        moves = { "Acid", "Lash" },
    },
    {
        name = "LEVIATHAN",
        tail = true,
        spare = "Gore",
        hp = 5000,
        speed = 14,
        damage = 56,
        color = 0xff487e,
        poise = 240,
        mass = 3.5,
        reach = 54,
        orbit = 36,
        evade = 0.1,
        moves = { "Rush", "Tail", "Slam" },
    },
}
-- Telegraphed enemy attacks. self = centred on the foe, otherwise on the target's position
-- when the wind-up starts. Every wind-up is at least 1.1 s so a 250 ms pilot can still react.
C.attacks = {
    Rush = { radius = 23, wind = 1.65, power = 1, self = false },
    Gore = { radius = 21, wind = 1.15, power = 0.8, self = true },
    Acid = { radius = 23, wind = 1.65, power = 1, self = false },
    Lash = { radius = 26, wind = 1.25, power = 0.85, self = true },
    Tail = { radius = 54, wind = 1.65, power = 1, self = true },
    Slam = { radius = 26, wind = 1.4, power = 1.1, self = false },
    Dive = { radius = 29, wind = 2.3, power = 1, self = false },
    Shock = { radius = 34, wind = 2.3, power = 1, self = true, unblockable = true },
    Crush = { radius = 30, wind = 2.8, power = 1.5, self = false },
}
-- LEVIATHAN • Kẻ Gác Khe Nứt. Phase thresholds follow MASTER_PROMPT 08 (70% and 35%).
C.boss = {
    title = "Kẻ Gác Khe Nứt",
    names = { "Đuôi Bão", "Vệt Sóng", "Lõi Rift" },
    phases = { 1, 0.70, 0.35 },
    plates = { { 130, 110, 105 }, { 170, 130, 130 }, { 170, 130, 130 } },
    poise = { 240, 220, 200 },
    scar = 0.5,
    roar = 1.4,
    ready = { 3.37, 3.04, 2.71 },
    -- Its great blow strains one part, another in every phase: for a while that part gives way as if it had no plate, and the bare flesh takes more.
    tender = { time = 3, more = 1.22, after = { Tail = 3, Slam = 2, Dive = 2 }, text = { [2] = "CHÂN HỞ  /  B nhắm chân", [3] = "ĐUÔI HỞ  /  B nhắm đuôi" } },
    crush = { every = { 0, 3, 2 }, expose = 1.4, stagger = 3, open = 6, bonus = 0.04 },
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
    hpScale = 2.7,
    -- Pacing: longer fights need softer blows and a real patch-up between waves.
    foeDamage = 0.6,
    waveRepair = 0.35,
    survive = 330, -- seconds a Survival match has to be held
    crisisEvery = 120,
    limit = 1200,
    -- Lag compensation. The server measures the ping itself, no client clock is trusted.
    -- net: average age of a broadcast frame. max: hard ceiling, however slow the link is.
    lag = { net = 0.04, max = 0.15, smooth = 0.2 },
    stages = { 2, 2, 1, 2, 1 },
    -- Pilot combat feel. See BALANCE.md for the reasoning behind each number.
    fight = {
        gather = 2.2, -- how fast a machine comes up to speed, a second: thousands of tonnes do not start at once
        settle = 3.0, -- and how fast it stops: it carries on a little after the stick is let go
        walk = { 10.5, 0.05 }, -- its walking pace: this many studs a second, and this part of its full speed
        runAfter = 0.9, -- it breaks into a run when it has gone one way for this long
        runFree = 42, -- and never towards a foe nearer than this, nor round it: there it steps
        swing = 1.6, -- how fast it turns to its foe, radians a second
        footing = 0.3, -- what is left of its speed while a blow winds up: the feet are set before the weight goes in
        buffer = 0.25,
        commit = 0.55,
        chain = 0.6,
        chainWind = { 1, 0.82, 1.05 },
        finisher = 1.65,
        finisherSync = 4,
        finisherRecover = 0.14,
        finisherHeat = 3,
        hitstun = 0.3,
        knock = 6,
        blockPush = 3,
        planted = 0.35,
        parryEnergy = 10,
        parryCool = 8,
        dodgeCounter = 0.9,
        dodgeEnergy = 10,
        dodgeSync = 5,
        dashRecover = 0.15,
        bossPin = 0.5,
        bossImmune = 5,
        poise = { Left = 14, Right = 16, Gun = 10, Pull = 12, Pin = 8, Finish = 0, Burst = 45 },
        parryPoise = 35,
        poiseDelay = 2.5,
        poiseRegen = 12,
        stagger = 1.6,
        bossStagger = 2.2,
        sac = 70,
        -- Aerial Punisher shakes the ground around the impact.
        shockRadius = 45,
        shockDamage = 90,
        shockPoise = 40,
    },
    -- Balance of a mech (Impact.luau). Every push adds to sway; what a body cannot answer makes it stagger, kneel or fall.
    -- A guarded blow hardly counts; one taken in the middle of a punch, from behind or on a bad leg counts more. After a fall it cannot be thrown again for a while.
    body = {
        unstable = 22,
        stagger = 30,
        heavy = 48,
        kneel = 78,
        fall = 108,
        delay = 1.4,
        regain = 15,
        guard = 0.22,
        open = 1.25,
        moving = 1.12,
        behind = 1.35,
        aside = 1.12,
        lame = 1.3,
        maimed = 1.15,
        boost = 0.6,
        held = 0.3,
        kneeling = 0.95,
        falling = 0.95,
        grounded = 0.8,
        recovering = 1.7,
        rolling = 0.5,
        immune = 5,
        taken = 0.5, -- share of a blow that still counts on a body that lies or gets up
        kick = 0.6, -- punches from the ground
        -- Limbs. worn counts the share of the whole hull that one limb has taken; only a heavy blow nobody guarded takes it off, and only from a hull that is nearly spent.
        armWorn = 0.14,
        armHull = 0.55,
        kneeWorn = 0.13,
        kneeHull = 0.6,
        kneeTime = 3.4, -- on that knee before the lock lets it limp
        ram = 0.65, -- the shoulder instead of a lost arm
        oneArm = 0.6, -- hold and haul with the arm that is left
        oneGuard = 1.5, -- what gets through a guard of one arm
        -- The foe: share of its hull that must go into one bare limb. The boss carries more of it.
        tailCut = 0.2,
        limbCut = 0.25,
        bossCut = 0.55,
        cutStun = 1.7,
        -- Holds: a foe that lands a grab does not let go at once. The blow itself is only paid in part, the rest when nobody breaks the hold.
        holdTime = 1.9,
        holdNow = 0.6, -- share of the blow paid when it grabs
        holdRest = 17, -- seconds in which the same machine cannot be held again
        holdPulls = 3, -- left and right in turn; one more for the boss, one more with one arm
        holdOpen = 3, -- seconds in which a foe that lost its grip is open
        holdSame = 0.3, -- the same hand counts again after this long
        holdFirst = 0.25,
        turnFrom = 0.35, -- a guard raised in this window turns the hold round; one try a hold
        turnTo = 0.85,
        -- how far apart the two stand, by kind of foe: an ape's arms are short, the snout of the winged kind is long, a tail needs room
        holdGap = { Clamp = { 16, 24, 32 }, BiteArm = { 16, 28, 35 }, TailWrap = { 16, 18, 24 } },
        catchGap = { 16, 28, 36 }, -- and when the pilot is the one who holds
        holdBack = 30, -- after a broken hold never further than this: the answer still reaches
        shotClose = 1.2, -- the cannon against the body that holds it
        throwDown = 1.5,
        throwWind = 0.8, -- from the key to the release: get under it, lift, turn
        -- Throws, both ways (Impact.lift and heave: 1 = just enough). From full on a whole throw, from low on a short one, from shove on only a push; weaker than that both go down.
        massPower = 0.7,
        liftOneArm = 0.62,
        full = 0.88,
        low = 0.62,
        shove = 0.36,
        throwAir = 0.55, -- seconds off the ground
        throwNear = 12, -- it lands this far from the thrower,
        throwMore = 16, -- and that much further for each full measure of strength
        throwRub = 90, -- how fast a body on the ground is slowed
        throwKeep = 0.4, -- what is left of its speed when it comes down
        throwUnit = 60, -- square into a wall at this speed, with the mass of a Razorback: work 1, see Blocks.walls
        wallHurt = 45, -- what a full throw against a house takes; it never kills
        ramTime = 0.6,
        ramSpeed = 46,
        wide = 7, -- half the breadth of a body, for walls
        foeWide = { 9, 10, 14 },
        stump = 0.78, -- pace and weight of a foe on three limbs
        slide = 9,
    },
    -- Enemy behaviour. Reaction times are measured from the visible wind-up, never from input.
    ai = {
        -- What it learns in a fight, always from what already happened.
        stumpOrbit = 9, -- on three limbs it keeps more room
        stumpRush = 0.35, -- and seldom charges
        fleeHp = 0.2, -- with a limb gone it backs off a second time
        hurtHp = 0.4, -- badly hurt it answers a hop at once
        hurtEvade = 0.1,
        riposte = 0.3,
        coverHits = 4, -- blows into the same bare place before it turns that place away
        coverTime = 1.6,
        coverRest = 14,
        cover = 0.85, -- what still gets through there; every other place is open
        punishRest = 8, -- seconds before it uses another blow that went into the air
        feintAfter = 2, -- parries in a row before it breaks off a blow halfway
        feintChance = 0.4,
        feintAt = 0.5,
        retarget = 0.5,
        threat = 0.6,
        threatCap = 150,
        threatDecay = 0.2,
        weak = 20,
        sticky = 25,
        -- Every blow aimed at a chassis makes it less interesting for a while, so attention rotates.
        tire = 22,
        tireKeep = 0.7,
        react = 0.2,
        hop = 16,
        hopTime = 0.2,
        evadeCd = 5,
        adapt = 0.02,
        habitCap = 8,
        habitDecay = 0.05,
        retreatHp = 0.3,
        retreatTime = 2,
        retreatRange = 70,
        patience = 2.5,
        slip = 2.3,
        shockCd = 10,
        repeatCap = 2,
        repeatPenalty = 0.35,
        strafe = 0.45,
        stuckReset = 5,
        skid = 2.4,
        crash = 16,
        pylon = 8, -- nobody stands inside a mooring pylon that still holds
        -- What suits the moment. Only what every eye can see: room, limbs, water, a house that comes down.
        room = 26, -- closer than this there is no way for a run-up
        likes = 1.6,
        dislikes = 0.55,
        wade = 0.75, -- a land beast in deep water; the two sea beasts gain instead
        swim = 1.1,
        flank = 2, -- seconds before it thinks again about which side it circles to
        quake = 36, -- a house that falls this near makes it leap away
        quakeRest = 0.6,
    },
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
