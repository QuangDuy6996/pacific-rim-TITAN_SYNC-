--!strict
-- What a blow does to a foe on four limbs. Channels as in KaijuMoves; written for a push to its right (+X) or from the front, side "L" is the mirror image.
-- The part that was met leaves at once ("thrown"), the neck and the shoulders follow, the hips come last, a hand or a foot catches the weight.
-- lay: the whole body over: pitch, roll (minus is to the right), weight on the ground, height over it (leg), turn. legN, legF: hind legs of a body that lies: forward, up, out (leg), pitch, weight.
local R: any = { moves = {}, groups = {}, names = {} }
local REST = { { 0, 0, 0, 0, 0 } }
local group = "Light"
local function add(name: string, m: any)
    m.name, m.group = name, group
    m.pawN, m.pawF = m.pawN or REST, m.pawF or REST
    R.moves[name], R.groups[name] = m, group
    table.insert(R.names, name)
end
add("KHeadKnock", { -- on the cheek: the skull goes, the neck is pulled after it
    long = 0.95,
    head = { { 0, 0, 0 }, { 0.07, -0.72, 0.06, thrown = 3 }, { 0.24, -0.55, -0.02 }, { 0.55, 0.14, -0.05 }, { 0.9, 0, 0 } }, jaw = { { 0, 0 }, { 0.08, 0.4 }, { 0.4, 0.1 }, { 0.9, 0 } },
    chest = { { 0, 0, 0, 0 }, { 0.06, 0, 0, 0 }, { 0.22, -0.15, 0.03, -0.07, thrown = 2 }, { 0.9, 0, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.14, 0, 0, 0, 0 }, { 0.32, -0.04, 0, 0.03, 0.03 }, { 0.9, 0, 0, 0, 0 } },
})
add("KChinUp", { -- from below or straight on the snout: the jaw shuts hard, the throat lies open for a moment
    long = 1.0,
    head = { { 0, 0, 0 }, { 0.08, 0, 0.62, thrown = 3 }, { 0.3, 0.05, 0.45 }, { 0.62, 0, -0.14 }, { 0.95, 0, 0 } }, jaw = { { 0, 0.2 }, { 0.05, 0 }, { 0.3, 0.55 }, { 0.8, 0 } },
    chest = { { 0, 0, 0, 0 }, { 0.07, 0, 0, 0 }, { 0.24, 0, 0.17, 0, thrown = 2 }, { 0.6, 0, -0.04, 0 }, { 0.95, 0, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.16, 0, 0, 0, 0 }, { 0.34, 0, -0.06, 0.05, 0 }, { 0.95, 0, 0, 0, 0 } },
})
add("KChestRock", { -- on the breast: the air goes out, the head nods over the fist
    long = 0.95,
    chest = { { 0, 0, 0, 0 }, { 0.08, 0, 0.13, 0, thrown = 3 }, { 0.3, 0, 0.09, 0 }, { 0.6, 0, -0.04, 0 }, { 0.9, 0, 0, 0 } }, head = { { 0, 0, 0 }, { 0.12, 0, -0.32 }, { 0.36, 0, 0.12 }, { 0.9, 0, 0 } }, jaw = { { 0, 0 }, { 0.1, 0.6 }, { 0.5, 0.2 }, { 0.9, 0 } },
    hip = { { 0, 0, 0, 0, 0 }, { 0.1, 0, 0, 0, 0 }, { 0.26, 0, -0.1, 0.05, 0 }, { 0.9, 0, 0, 0, 0 } },
})
add("KShoulderGive", { -- on the left shoulder: it dips and turns in, that hand lets go and takes the ground again nearer
    long = 1.1,
    chest = { { 0, 0, 0, 0 }, { 0.08, -0.24, -0.03, 0.1, thrown = 3 }, { 0.36, -0.16, -0.02, 0.06 }, { 1.05, 0, 0, 0 } }, head = { { 0, 0, 0 }, { 0.1, 0.24, 0.02 }, { 0.4, 0.34, 0.06 }, { 1.05, 0, 0 } }, jaw = { { 0, 0 }, { 0.2, 0.4 }, { 0.7, 0 } },
    hip = { { 0, 0, 0, 0, 0 }, { 0.12, 0, 0, 0, 0 }, { 0.32, -0.06, 0, 0.05, 0.05 }, { 1.05, 0, 0, 0, 0 } },
    pawF = { { 0, 0, 0, 0, 0 }, { 0.1, 0, 0, 0, 0 }, { 0.3, -0.1, 0.17, -0.06, 0.2 }, { 0.48, -0.12, 0, -0.04, 0 }, { 0.8, -0.08, 0.06, 0, 0 }, { 1.0, 0, 0, 0, 0 } }, marks = { { 0.48, "HandPlant" } },
})
add("KLegGive", { -- a hind leg: that hip drops, the back swings over the other one
    long = 1.1,
    hip = { { 0, 0, 0, 0, 0 }, { 0.1, 0.12, 0, 0.17, 0.07, thrown = 2 }, { 0.4, 0.1, 0.02, 0.15, 0.06 }, { 1.05, 0, 0, 0, 0 } }, chest = { { 0, 0, 0, 0 }, { 0.16, -0.1, 0.12, -0.04 }, { 0.5, -0.05, 0.08, 0 }, { 1.05, 0, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.2, 0.2, 0.18 }, { 0.6, 0.25, 0 }, { 1.05, 0, 0 } }, jaw = { { 0, 0 }, { 0.14, 0.5 }, { 0.6, 0 } }, marks = { { 0.1, "Strain" } },
})
add("KBackBow", { -- on the back: it bends down under the blow, the head comes up with a scream
    long = 1.15,
    chest = { { 0, 0, 0, 0 }, { 0.09, 0, -0.17, 0, thrown = 3 }, { 0.35, 0, -0.12, 0 }, { 0.7, 0, 0.05, 0 }, { 1.1, 0, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.12, 0, 0.04, 0.16, 0, thrown = 2 }, { 0.4, 0, 0.02, 0.1, 0 }, { 1.1, 0, 0, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.1, 0, 0 }, { 0.3, 0.1, 0.62 }, { 0.6, -0.1, 0.4 }, { 1.1, 0, 0 } }, jaw = { { 0, 0 }, { 0.2, 0.95 }, { 0.65, 0.8 }, { 1.05, 0 } },
})
add("KTailJerk", { -- on the tail: it whips away, the hips are pulled round
    long = 1.1,
    tail = { { 0, 0, 0 }, { 0.12, 0.42, 0.1, thrown = 2 }, { 0.45, -0.2, 0.14 }, { 1.05, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.16, 0.16, 0, 0.06, 0.05 }, { 1.05, 0, 0, 0, 0 } }, head = { { 0, 0, 0 }, { 0.3, 0.5, 0.1 }, { 0.7, 0.4, 0 }, { 1.05, 0, 0 } }, jaw = { { 0, 0 }, { 0.25, 0.6 }, { 0.9, 0 } },
})
group = "Medium"
add("KHeadThrown", { -- the whole front end follows the skull; the other hand has to reach far out to catch it
    long = 1.45,
    head = { { 0, 0, 0 }, { 0.09, -0.98, 0.12, thrown = 3 }, { 0.36, -0.8, -0.2 }, { 0.75, -0.1, -0.3 }, { 1.1, 0.12, 0.06 }, { 1.4, 0, 0 } }, jaw = { { 0, 0 }, { 0.1, 0.7 }, { 0.6, 0.45 }, { 1.2, 0 } },
    chest = { { 0, 0, 0, 0 }, { 0.08, 0, 0, 0 }, { 0.28, -0.42, 0.08, -0.1, thrown = 2 }, { 0.62, -0.34, -0.04, -0.13 }, { 1.4, 0, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.16, 0, 0, 0, 0 }, { 0.42, -0.14, -0.05, 0.08, 0.12 }, { 0.8, -0.1, -0.03, 0.08, 0.1 }, { 1.4, 0, 0, 0, 0 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.16, 0, 0, 0, 0 }, { 0.36, 0.3, 0.3, 0.05, 0.3 }, { 0.54, 0.4, 0, 0.02, 0 }, { 0.95, 0.4, 0, 0.02, 0 }, { 1.15, 0.18, 0.1, 0, 0 }, { 1.35, 0, 0, 0, 0 } }, marks = { { 0.54, "HandPlant" } },
})
add("KRear", { -- driven up from in front: both hands leave the ground and come down again one after the other
    long = 1.6,
    chest = { { 0, 0, 0, 0 }, { 0.1, 0, 0.14, 0, thrown = 2 }, { 0.45, 0, 0.5, 0 }, { 0.6, 0, 0.47, 0 }, { 0.92, 0, -0.1, 0, snap = 1.8 }, { 1.15, 0, -0.05, 0 }, { 1.55, 0, 0, 0 } }, head = { { 0, 0, 0 }, { 0.1, 0, 0.4, thrown = 2 }, { 0.5, 0.15, 0.1 }, { 0.95, 0, -0.25 }, { 1.55, 0, 0 } }, jaw = { { 0, 0 }, { 0.3, 0.8 }, { 0.8, 0.5 }, { 1.3, 0 } },
    hip = { { 0, 0, 0, 0, 0 }, { 0.12, 0, -0.06, 0.02, 0 }, { 0.5, 0, -0.2, 0.1, 0 }, { 0.92, 0, -0.04, 0.1, 0 }, { 1.55, 0, 0, 0, 0 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.12, 0, 0, 0, 0 }, { 0.45, 0.16, 0.62, 0.1, 0.7 }, { 0.92, 0.06, 0, 0.08, 0, snap = 1.6 }, { 1.3, 0.04, 0.05, 0.03, 0 }, { 1.5, 0, 0, 0, 0 } }, pawF = { { 0, 0, 0, 0, 0 }, { 0.16, 0, 0, 0, 0 }, { 0.5, 0.2, 0.72, 0.02, 0.9 }, { 1.04, 0.08, 0, 0.02, 0, snap = 1.6 }, { 1.4, 0.04, 0.05, 0, 0 }, { 1.55, 0, 0, 0, 0 } },
    marks = { { 0.92, "HandPlant" }, { 1.04, "HandPlant" } },
})
add("KSideShove", { -- the whole body goes sideways over the outer hand and foot, sinks on them and pushes back
    long = 1.5,
    hip = { { 0, 0, 0, 0, 0 }, { 0.12, 0.05, 0, 0.03, 0.16, thrown = 2 }, { 0.42, 0.06, 0, 0.15, 0.3 }, { 0.8, 0.03, 0, 0.12, 0.2 }, { 1.45, 0, 0, 0, 0 } }, chest = { { 0, 0, 0, 0 }, { 0.12, 0.1, 0, -0.14, thrown = 2 }, { 0.44, 0.04, -0.06, -0.24 }, { 0.85, 0, 0, -0.1 }, { 1.45, 0, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.14, 0.35, 0.06 }, { 0.5, 0.45, 0.05 }, { 1.45, 0, 0 } }, jaw = { { 0, 0 }, { 0.2, 0.55 }, { 0.9, 0.1 }, { 1.4, 0 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.1, 0, 0, 0, 0 }, { 0.26, 0.26, 0.22, 0, 0.2 }, { 0.42, 0.36, 0, 0, 0 }, { 1.0, 0.36, 0, 0, 0 }, { 1.2, 0.16, 0.1, 0, 0 }, { 1.4, 0, 0, 0, 0 } }, pawF = { { 0, 0, 0, 0, 0 }, { 0.44, 0, 0, 0, 0 }, { 0.62, -0.1, 0.14, 0, 0.1 }, { 0.78, -0.14, 0, 0, 0 }, { 1.2, -0.1, 0.06, 0, 0 }, { 1.4, 0, 0, 0, 0 } },
    marks = { { 0.42, "HandPlant" }, { 0.78, "HandPlant" } },
})
add("KArmFold", { -- the left arm gives: the shoulder nearly meets the ground, the elbow stops it
    long = 1.5,
    chest = { { 0, 0, 0, 0 }, { 0.12, 0.1, -0.1, 0.1, thrown = 2 }, { 0.42, 0.16, -0.26, 0.3 }, { 0.8, 0.12, -0.22, 0.26 }, { 1.45, 0, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.44, 0.06, 0.06, 0.1, -0.08 }, { 0.8, 0.05, 0.05, 0.08, -0.06 }, { 1.45, 0, 0, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.42, -0.1, 0.25 }, { 0.8, -0.2, 0.3 }, { 1.45, 0, 0 } }, jaw = { { 0, 0 }, { 0.2, 0.6 }, { 0.9, 0.3 }, { 1.4, 0 } },
    pawF = { { 0, 0, 0, 0, 0 }, { 0.12, 0.02, 0, -0.04, 0 }, { 0.42, 0.1, 0, -0.16, 0 }, { 0.8, 0.1, 0, -0.16, 0 }, { 1.05, 0.05, 0.1, -0.04, 0 }, { 1.25, 0, 0, 0, 0 } }, marks = { { 0.42, "HandPlant" } },
})
group = "Heavy"
add("KChinPlough", { -- struck down or from behind: both arms fold, the chin meets the ground, the hind legs still stand; it heaves itself up
    long = 1.95,
    chest = { { 0, 0, 0, 0 }, { 0.14, 0, -0.16, 0, thrown = 2 }, { 0.5, 0, -0.42, 0, snap = 1.5 }, { 0.62, 0, -0.38, 0 }, { 1.1, 0, -0.4, 0 }, { 1.6, 0, 0.08, 0 }, { 1.9, 0, 0, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.5, 0, 0.12, 0.04, 0 }, { 1.1, 0, 0.1, 0.06, 0 }, { 1.9, 0, 0, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.2, 0, -0.1 }, { 0.5, 0.1, 0.42 }, { 1.1, 0.15, 0.4 }, { 1.45, 0, 0.1 }, { 1.62, -0.2, 0.05 }, { 1.76, 0.14, 0.05 }, { 1.9, 0, 0 } }, jaw = { { 0, 0 }, { 0.3, 0.6 }, { 0.5, 0.05 }, { 1.0, 0.4 }, { 1.7, 0 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.2, 0.03, 0, -0.06, 0 }, { 0.5, 0.16, 0, -0.2, 0 }, { 1.1, 0.16, 0, -0.2, 0 }, { 1.35, 0.06, 0.12, 0, 0 }, { 1.55, 0, 0, 0, 0 } }, pawF = { { 0, 0, 0, 0, 0 }, { 0.2, 0.03, 0, -0.06, 0 }, { 0.54, 0.18, 0, -0.18, 0 }, { 1.2, 0.18, 0, -0.18, 0 }, { 1.45, 0.06, 0.12, 0, 0 }, { 1.65, 0, 0, 0, 0 } },
    marks = { { 0.5, "HeadDown" }, { 1.55, "HandPlant" }, { 1.65, "HandPlant" } },
})
add("KSitBack", { -- thrown back on its haunches, the hands claw the air, then the whole front falls forward again
    long = 1.95,
    hip = { { 0, 0, 0, 0, 0 }, { 0.14, 0, -0.12, 0.08, 0, thrown = 2 }, { 0.5, 0, -0.26, 0.42, 0.04 }, { 0.85, 0, -0.24, 0.4, 0.04 }, { 1.35, 0, 0.02, 0.12, 0 }, { 1.9, 0, 0, 0, 0 } }, chest = { { 0, 0, 0, 0 }, { 0.12, 0, 0.2, 0, thrown = 2 }, { 0.5, -0.1, 0.62, -0.06 }, { 0.85, 0.1, 0.55, 0.05 }, { 1.25, 0, -0.14, 0, snap = 1.7 }, { 1.45, 0, -0.08, 0 }, { 1.9, 0, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.1, 0, 0.5, thrown = 2 }, { 0.55, 0.2, 0 }, { 0.9, -0.2, -0.1 }, { 1.27, 0, -0.35 }, { 1.9, 0, 0 } }, jaw = { { 0, 0 }, { 0.3, 0.9 }, { 0.9, 0.6 }, { 1.5, 0 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.1, 0, 0, 0, 0 }, { 0.48, 0.34, 0.8, 0.16, 1 }, { 0.85, 0.2, 0.9, 0.26, 0.8 }, { 1.25, 0.08, 0, 0.1, 0, snap = 1.7 }, { 1.6, 0.05, 0.05, 0.04, 0 }, { 1.85, 0, 0, 0, 0 } }, pawF = { { 0, 0, 0, 0, 0 }, { 0.12, 0, 0, 0, 0 }, { 0.52, 0.3, 0.95, 0.05, 1.1 }, { 0.9, 0.36, 0.8, 0.12, 0.9 }, { 1.34, 0.1, 0, 0.04, 0, snap = 1.7 }, { 1.65, 0.05, 0.05, 0, 0 }, { 1.9, 0, 0, 0, 0 } },
    marks = { { 0.5, "KaijuFall" }, { 1.25, "HandPlant" }, { 1.34, "HandPlant" } },
})
group = "Fall"
local LIEN = { 2.8, -0.28, 0.1, 0.12, 0.3 } -- the arm under it, folded before the breast
local LIEF = { 2.8, -0.55, 0.3, 0.3, 0.5 }
add("KFallSide", { -- over the outer hand: shoulder, flank, hip, then the skull; the free claws still grab for hold
    long = 2.8, stay = true,
    lay = { { 0, 0, 0, 0, 0, 0 }, { 0.22, 0, -0.1, 0, 0, 0 }, { 0.62, 0, -0.62, 0.5, 0, 0 }, { 0.95, 0, -1.42, 1, 0, 0, snap = 1.8 }, { 1.08, 0, -1.3, 1, 0, 0 }, { 1.25, 0, -1.4, 1, 0, 0 }, { 2.8, 0, -1.4, 1, 0, 0 } },
    hip = { { 0, 0, 0, 0, 0 }, { 0.2, 0, 0, 0.05, 0.12, thrown = 2 }, { 0.6, 0.04, 0, 0.12, 0.1 }, { 1.0, 0, 0, 0, 0 }, { 2.8, 0, 0, 0, 0 } }, chest = { { 0, 0, 0, 0 }, { 0.2, -0.2, 0.02, -0.14, thrown = 2 }, { 0.62, -0.3, -0.1, -0.1 }, { 0.95, 0, -0.06, 0 }, { 1.5, 0.12, -0.02, 0 }, { 2.8, 0.06, -0.02, 0 } },
    head = { { 0, 0, 0 }, { 0.12, -0.6, 0.1, thrown = 2 }, { 0.7, 0.5, 0.1 }, { 1.02, 0.4, 0.05 }, { 1.16, -0.16, 0, snap = 1.8 }, { 1.6, 0.05, 0.05 }, { 2.8, -0.05, 0 } }, jaw = { { 0, 0 }, { 0.2, 0.8 }, { 1.1, 0.5 }, { 1.18, 0.1 }, { 1.6, 0.35 }, { 2.8, 0.2 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.2, 0.2, 0.2, 0, 0.2 }, { 0.6, 0, 0.1, 0.12, 0.2 }, { 0.95, -0.26, 0.12, 0.16, 0.3 }, LIEN }, pawF = { { 0, 0, 0, 0, 0 }, { 0.4, 0.1, 0.1, 0, 0.2 }, { 0.8, 0.4, 0.5, 0.2, 0.8 }, { 1.2, 0.1, 0.3, 0.3, 0.4 }, { 1.7, 0.2, 0.42, 0.1, 0.8 }, { 2.2, -0.5, 0.3, 0.3, 0.5 }, LIEF },
    legN = { { 0, 0, 0, 0, 0, 0 }, { 0.6, 0, 0, 0, 0, 0 }, { 1.0, 0.2, 0.2, -0.05, 0.1, 1 }, { 2.8, 0.15, 0.25, -0.05, 0.1, 1 } }, legF = { { 0, 0, 0, 0, 0, 0 }, { 0.5, 0, 0, 0, 0, 0 }, { 0.9, -0.2, 0.3, 0.2, 0.3, 1 }, { 1.4, 0.3, 0.4, 0.1, 0.2, 1 }, { 1.9, -0.1, 0.2, 0.05, 0.2, 1 }, { 2.4, 0.1, 0.25, 0.05, 0.2, 1 }, { 2.8, 0.1, 0.25, 0.05, 0.2, 1 } },
    tail = { { 0, 0, 0 }, { 0.5, 0.3, 0.1 }, { 1.1, -0.16, 0.02 }, { 2.8, -0.05, 0 } }, wing = { { 0, 0 }, { 0.5, 0.16 }, { 0.95, 0 }, { 2.8, 0 } },
    marks = { { 0.95, "KaijuFall" }, { 1.16, "HeadDown" } },
})
add("KFallBack", { -- torn up from in front: it stands on its hind legs for a moment, loses them and goes over sideways
    long = 3.0, stay = true,
    chest = { { 0, 0, 0, 0 }, { 0.12, 0, 0.2, 0, thrown = 2 }, { 0.5, 0.1, 0.72, 0 }, { 0.75, 0.3, 0.7, -0.1 }, { 1.2, 0.1, 0.06, 0 }, { 3, 0.05, -0.02, 0 } }, hip = { { 0, 0, 0, 0, 0 }, { 0.5, 0, -0.16, 0.12, 0 }, { 0.8, 0.12, -0.2, 0.3, 0.1 }, { 1.2, 0, 0, 0, 0 }, { 3, 0, 0, 0, 0 } },
    lay = { { 0, 0, 0, 0, 0, 0 }, { 0.6, 0.06, -0.12, 0, 0, 0 }, { 0.85, 0.06, -0.7, 0.6, 0, 0 }, { 1.2, 0, -1.48, 1, 0, 0, snap = 1.8 }, { 1.34, 0, -1.36, 1, 0, 0 }, { 1.52, 0, -1.46, 1, 0, 0 }, { 3, 0, -1.46, 1, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.1, 0, 0.55, thrown = 2 }, { 0.6, 0.2, 0.3 }, { 1.1, 0.5, 0.1 }, { 1.42, -0.18, 0, snap = 1.8 }, { 1.8, 0, 0.06 }, { 3, -0.05, 0 } }, jaw = { { 0, 0 }, { 0.3, 0.9 }, { 1.3, 0.6 }, { 1.44, 0.1 }, { 2, 0.4 }, { 3, 0.2 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.12, 0, 0, 0, 0 }, { 0.45, 0.3, 0.7, 0.1, 0.9 }, { 0.85, 0.1, 0.3, 0.12, 0.5 }, { 1.2, -0.26, 0.2, 0.16, 0.3 }, { 3, -0.28, 0.2, 0.16, 0.3 } }, pawF = { { 0, 0, 0, 0, 0 }, { 0.14, 0, 0, 0, 0 }, { 0.55, 0.4, 1.05, 0.05, 1.2 }, { 1.0, 0.5, 0.8, 0.1, 1 }, { 1.5, 0.1, 0.35, 0.3, 0.5 }, { 2.0, 0.2, 0.42, 0.1, 0.8 }, { 2.5, -0.5, 0.3, 0.3, 0.5 }, { 3, -0.55, 0.3, 0.3, 0.5 } },
    legN = { { 0, 0, 0, 0, 0, 0 }, { 0.8, 0, 0, 0, 0, 0 }, { 1.2, 0.25, 0.25, -0.05, 0.1, 1 }, { 3, 0.15, 0.25, -0.05, 0.1, 1 } }, legF = { { 0, 0, 0, 0, 0, 0 }, { 0.75, 0, 0, 0, 0, 0 }, { 1.1, 0.4, 0.4, 0.2, 0.3, 1 }, { 1.6, -0.1, 0.3, 0.1, 0.2, 1 }, { 2.1, 0.2, 0.3, 0.05, 0.2, 1 }, { 3, 0.1, 0.25, 0.05, 0.2, 1 } },
    tail = { { 0, 0, 0 }, { 0.6, 0, -0.1 }, { 1.2, -0.2, 0.04 }, { 3, -0.05, 0 } }, wing = { { 0, 0 }, { 0.42, 0.2 }, { 1.0, 0 }, { 3, 0 } },
    marks = { { 1.2, "KaijuFall" }, { 1.42, "HeadDown" } },
})
add("KDieSide", { -- the last blow: nothing holds any more; slower, no hand reaches out, one long breath and it is still
    long = 4.2, stay = true,
    hip = { { 0, 0, 0, 0, 0 }, { 0.25, 0, -0.02, 0.06, 0.06 }, { 0.9, 0.05, 0, 0.34, 0.12 }, { 1.7, 0, 0, 0.05, 0 }, { 4.2, 0, 0, 0.05, 0 } }, chest = { { 0, 0, 0, 0 }, { 0.12, -0.2, 0.12, -0.08, thrown = 2 }, { 0.6, 0, 0.26, 0 }, { 1.1, -0.1, -0.16, -0.1 }, { 1.7, 0, -0.04, 0 }, { 2.6, 0.03, 0.03, 0 }, { 3.5, 0, -0.05, 0 }, { 4.2, 0, -0.05, 0 } },
    lay = { { 0, 0, 0, 0, 0, 0 }, { 0.85, 0, -0.1, 0, 0, 0 }, { 1.2, 0, -0.5, 0.6, 0, 0 }, { 1.65, 0, -1.46, 1, 0, 0, snap = 1.9 }, { 1.78, 0, -1.37, 1, 0, 0 }, { 1.95, 0, -1.46, 1, 0, 0 }, { 4.2, 0, -1.48, 1, 0, 0 } },
    head = { { 0, 0, 0 }, { 0.1, -0.5, 0.2, thrown = 2 }, { 0.6, 0.1, 0.62 }, { 1.2, 0, -0.1 }, { 1.74, 0.4, 0 }, { 1.9, -0.2, -0.05, snap = 1.8 }, { 2.2, -0.14, -0.05 }, { 4.2, -0.2, -0.08 } }, jaw = { { 0, 0 }, { 0.4, 1 }, { 1.2, 0.6 }, { 1.92, 0.12 }, { 2.6, 0.45 }, { 3.6, 0.3 }, { 4.2, 0.3 } },
    pawN = { { 0, 0, 0, 0, 0 }, { 0.7, 0, 0, 0, 0 }, { 1.2, 0.06, 0, -0.06, 0 }, { 1.65, -0.2, 0.06, 0.06, 0.3 }, { 4.2, -0.26, 0.06, 0.08, 0.3 } }, pawF = { { 0, 0, 0, 0, 0 }, { 0.8, 0, 0, 0, 0 }, { 1.3, 0.05, 0.1, -0.05, 0.2 }, { 1.7, 0, 0.3, 0.1, 0.5 }, { 2.1, -0.5, 0.26, 0.3, 0.4 }, { 4.2, -0.6, 0.24, 0.32, 0.4 } },
    legN = { { 0, 0, 0, 0, 0, 0 }, { 1.2, 0, 0, 0, 0, 0 }, { 1.7, 0.1, 0.15, -0.05, 0.1, 1 }, { 4.2, 0.1, 0.15, -0.05, 0.1, 1 } }, legF = { { 0, 0, 0, 0, 0, 0 }, { 1.15, 0, 0, 0, 0, 0 }, { 1.65, -0.06, 0.2, 0.1, 0.1, 1 }, { 2.0, 0.02, 0.16, -0.05, 0.1, 1 }, { 4.2, 0.02, 0.16, -0.05, 0.1, 1 } },
    tail = { { 0, 0, 0 }, { 0.6, 0.2, 0.12 }, { 1.7, -0.1, 0 }, { 2.4, 0, 0 }, { 4.2, 0, 0 } }, marks = { { 1.65, "KaijuFall" }, { 1.9, "HeadDown" } },
})
group = "GetUp"
add("KRiseSide", { -- from the side: it swings its legs under itself, the free hand takes hold, the shoulders first, a shake
    long = 2.4, ease = 0.3,
    lay = { { 0, 0, -1.4, 1, 0, 0 }, { 0.25, 0, -1.5, 1, 0, 0 }, { 0.8, 0, -0.7, 0.8, 0, 0 }, { 1.25, 0, -0.08, 0.2, 0, 0 }, { 1.5, 0, 0, 0, 0, 0 } },
    hip = { { 0, 0, 0, 0, 0 }, { 0.8, 0, 0, 0.2, 0 }, { 1.4, 0, 0, 0.2, 0 }, { 1.9, 0, 0, 0.02, 0 }, { 2.35, 0, 0, 0, 0 } }, chest = { { 0, 0.06, -0.02, 0 }, { 0.3, -0.2, -0.05, 0 }, { 0.9, 0.2, 0.1, 0 }, { 1.4, 0, 0.12, 0 }, { 2.0, 0, 0.04, 0 }, { 2.35, 0, 0, 0 } },
    head = { { 0, -0.05, 0 }, { 0.5, 0.5, 0.2 }, { 1.3, 0.1, 0.1 }, { 1.62, -0.32, 0.05 }, { 1.8, 0.3, 0.05 }, { 1.98, -0.18, 0.05 }, { 2.35, 0, 0 } }, jaw = { { 0, 0.2 }, { 1.4, 0.1 }, { 1.7, 0.8 }, { 2.2, 0 } },
    pawN = { { 0, -0.28, 0.1, 0.12, 0.3 }, { 0.6, 0.05, 0.12, 0.1, 0.2 }, { 1.0, 0.1, 0, 0.05, 0 }, { 1.6, 0.1, 0, 0.05, 0 }, { 1.8, 0.05, 0.06, 0, 0 }, { 2.0, 0, 0, 0, 0 } }, pawF = { { 0, -0.55, 0.3, 0.3, 0.5 }, { 0.4, 0.2, 0.5, 0.2, 0.6 }, { 0.85, 0.05, 0.02, 0.1, 0 }, { 1.5, 0, 0, 0, 0 } },
    legN = { { 0, 0.15, 0.25, -0.05, 0.1, 1 }, { 0.6, 0.1, 0.12, 0, 0, 1 }, { 1.1, 0, 0, 0, 0, 0.4 }, { 1.3, 0, 0, 0, 0, 0 } }, legF = { { 0, 0.1, 0.25, 0.05, 0.2, 1 }, { 0.6, 0, 0.05, 0.05, 0, 1 }, { 1.1, 0, 0, 0, 0, 0.4 }, { 1.3, 0, 0, 0, 0, 0 } },
    marks = { { 0.85, "HandPlant" }, { 1.25, "Settle" } },
})
-- b: the contact (shared/Impact). body: { last = name, dead = boolean, busy = its own blow is on the way }. Returns the motion, its side, and the share of the push for the springs.
function R.pick(b: any, body: any): (string?, string, number)
    local part = b.part
    local own = if string.sub(part, 1, 4) == "Left" then "L" elseif string.sub(part, 1, 5) == "Right" then "R" else ""
    if own ~= "" then part = string.sub(part, if own == "L" then 5 else 6) end
    local x, z = b.px, b.pz
    local right = if math.abs(x) > 0.12 then x > 0 elseif own ~= "" then own == "L" else b.id % 2 == 0
    local to = if right then "R" else "L"
    local across, behind = math.abs(x) > math.abs(z) * 1.05, z > 0.4
    local head = part == "Head" or part == "Eyes" or part == "Jaw" or part == "Neck"
    local arm = part == "Shoulder" or part == "Arm" or part == "Forearm" or part == "Hand" or part == "Claw"
    local leg = part == "Leg" or part == "Knee" or part == "Foot" or part == "Pelvis"
    local power = math.clamp(b.force / 46, 0.35, 1.5)
    if body.dead then return if behind and not across then "Collapse" else "KDieSide", to, 0.4 end
    if body.busy and b.class ~= "FALL" and b.class ~= "HEAVY" then return nil, to, power end
    local list: { string } = {}
    local function add(name: string) table.insert(list, name) end
    if b.class == "FALL" then
        if across or leg then add("KFallSide") add("Topple") elseif behind or b.py < -0.4 then add("Topple") add("KFallSide") else add("KFallBack") add("KFallSide") end
    elseif b.class == "HEAVY" then
        if behind or b.py < -0.4 then add("KChinPlough") elseif across then add("Reel") add("KSideShove") elseif arm then add("KArmFold") else add("KSitBack") add("KRear") end
        add("Reel")
    elseif b.class == "MEDIUM" then
        if head then if across or math.abs(x) > 0.3 then add("KHeadThrown") end add("KRear") add("KHeadThrown")
        elseif arm then add("KArmFold") add("KShoulderGive")
        elseif leg then add("KLegGive") add("KSideShove")
        elseif across then add("KSideShove") add("KHeadThrown")
        elseif behind then add("KBackBow") add("KChinPlough")
        else add("KRear") add("KChestRock") end
    else
        if part == "Tail" then add("KTailJerk") elseif behind then add("KBackBow") elseif head then add(if across or math.abs(x) > 0.35 then "KHeadKnock" else "KChinUp") elseif arm then add("KShoulderGive") elseif leg then add("KLegGive") else add("KChestRock") add("KHeadKnock") end
    end
    local name = list[1]
    for _, n in ipairs(list) do if n ~= body.last then name = n break end end
    if own ~= "" and (name == "KShoulderGive" or name == "KArmFold") then to = if own == "L" then "R" else "L" end
    return name, to, if b.class == "FALL" then 0.3 else 0.5
end
R.rise = { KFallSide = "KRiseSide", KFallBack = "KRiseSide", Topple = "Rise" }
return R
