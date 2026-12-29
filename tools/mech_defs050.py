"""What tools/mech_game050.py has to know about each source file.

A bone's name without DEF-, side and segment number is looked up in the table; a bone that is not in it follows its parent.
"""
FINGERS = {f"{b}.{n:02d}": f"{j}{n}" for b, j in (("thumb", "Thumb"), ("f_index", "Index"), ("f_middle", "Middle"), ("f_ring", "Ring"), ("f_pinky", "Pinky")) for n in (1, 2, 3)}
BIPED = {
    "spine": "Pelvis", "pelvis": "Pelvis", "spine.001": "Spine", "spine.002": "Waist", "spine.003": "Torso", "spine.004": "Neck", "spine.005": "Neck", "spine.006": "Head",
    "shoulder": "Shoulder", "upper_arm": "UpperArm", "forearm": "Forearm", "hand": "Hand", "palm": "Hand", "thigh": "Thigh", "shin": "Shin", "foot": "Foot", "toe": "Toe", **FINGERS,
}
MECHS = {
    # sheets: material -> (sheet, left, top, size) in a sheet of 1. bands: heights of the bending waist, bottom to top.
    "Gipsy": {
        "rig": "Gipsy_Danger_rig", "budget": (68000, 26000, 7800), "bones": {**BIPED, "sword": "Sword", "chest_plate": "Chest", "shoulder_plate.1": "Plate", "shoulder_plate.2": "Plate", "arm_panel.1": "PanelA", "arm_panel.2": "PanelB", "arm_panel.3": "PanelC",
                                                                              "chest_plate_piston_1": "PistonA", "chest_plate_piston_2": "PistonB", "chest_plate_piston_3": "PistonC", "chest_plate_piston_4": "PistonD",
                                                                              "hand_core": "HandCore", **{f"{b}_piston.{n:02d}": f"{j}{n}" for b, j in (("thumb", "Thumb"), ("f_index", "Index"), ("f_middle", "Middle"), ("f_ring", "Ring"), ("f_pinky", "Pinky")) for n in (1, 2)}, "plasma_barrel": "Caster", "engine.1": "EngineA", "engine.2": "EngineB", **{f"hand_panel.{n:02d}": f"Palm{n}" for n in range(1, 9)}},
        "kit": "gipsy", "solid": {"Sword.L", "Sword.R"},
        "lit": {"Turbine", "Visor"},
        "skip": {"Neck deform", "Torso deform", "Sword boolean", "Plasma energy.L", "Plasma energy.R", "smd_bone_vis",
                 *(f"Cylinder.{n:03d}" for n in (*range(38, 43), *range(48, 53)))},  # rods of the finger pistons: held at one end only they stick out of a fist
        "raw": {"Sword.L", "Sword.R"},
        "objects": {"TorsoArmor": "ChestArmor", "innercollar.1.R.001": "Torso", "innercollar.1.l.001": "Torso", "Sword.L": "Sword_L", "Sword.R": "Sword_R", "innerskeleton2.002": "Turbine", "BackneckPieces.001": "Neck", "BackneckPieces.002": "Neck"},
        "split": {**{f"Sword.{t}": (lambda c, t=t: "Sword" + ("" if (k := int((46.6 - c.z) / 2.9)) <= 0 else str(min(k, 9))) + "_" + t) for t in "LR"}, "TorsoArmor": lambda c: "ChestCollar" if c.z > 68 and abs(c.x) > 3 else "ChestBack" if c.y > 2 else "ChestArmor"},
        "at": {"ChestArmor": (0, -1.5, 66), "ChestCollar": (0, 1.8, 70), "ChestBack": (0, 6, 66), "Turbine": (0, -3.85, 60.33), "Sword_L": (18.14, 1.42, 46.96), "Sword_R": (-18.14, 1.42, 46.96)},
        "sheets": {"Main": (0, 0, 0, 1), "Metal": (1, 0, 0, 0.5), "Metal1": (1, 0.5, 0, 0.5), "Gold": (1, 0, 0.5, 0.25), "Piston": (1, 0.25, 0.5, 0.25), "Red": (1, 0, 0.75, 0.25), "Turbine": (1, 0.5, 0.5, 0.5), "Visor": (1, 0.25, 0.75, 0.125), "Sword1": (1, 0.375, 0.75, 0.125), "Sword": (1, 0.25, 0.875, 0.125), "Visor2": (1, 0.375, 0.875, 0.125)},
        "glow": {"Lights": ((1.0, 0.83, 0.35), 1), "Plasma": ((0.12, 0.73, 1.0), 1), "Thrust": ((1.0, 0.52, 0.16), 1), "Tube": ((0.16, 0.45, 1.0), 1)}, "shine": {"Turbine": 0.9, "Visor": 0.25},
        "detail": {"Head": 1.8, "TorsoArmor": 1.7, "Main": 1.5, "Thigh": 1.4, "Shin": 1.5, "Foot": 1.6, "Cylinder": 1.5, "BackneckPieces": 0.5, "neckpiston": 0.45, "NeckBar": 0.5, "Enginel": 1, "Kit_Rack": 2.6, "Kit_EngineA": 3.2, "Kit_EngineB": 3.2, "Sword": 0.8},
    },
    "Striker": {
        "rig": "Striker_Eureka", "budget": (66000, 26000, 9000), "bones": BIPED, "skip": {"ChestFoillerMesh"}, "raw": set(), "objects": {"L_Blade1": "Blade_L", "L_Blade2": "Blade_L", "R_Blade1": "Blade_R", "R_Blade2": "Blade_R"}, "at": {},
        "sheets": {"SE_Body": (0, 0, 0, 1), "SE_Limbs": (1, 0, 0, 1), "SE_Internals": (2, 0, 0, 1), "SE_Lights": (3, 0, 0, 1)}, "glow": {}, "shine": {"SE_Lights": 1},
        "detail": {"Head 1": 1.7, "Chest": 1.6, "Neck": 0.8},
    },
    "Atlas": {
        "rig": "Atlas_Destroyer_rig", "budget": (62000, 25000, 9000), "bones": BIPED, "skip": {"Atlas_abdomen_deformer"}, "raw": set(), "objects": {}, "at": {},
        "sheets": {"Atlas_chest": (0, 0, 0, 0.5), "Atlas_head": (0, 0.5, 0, 0.5), "Atlas_back": (0, 0, 0.5, 0.5), "Atlas_default_shoulder": (0, 0.5, 0.5, 0.5),
                   "Atlas_legs": (1, 0, 0, 0.5), "Atlas_feet": (1, 0.5, 0, 0.5), "Atlas_default_arm": (1, 0, 0.5, 0.5), "Atlas_pelvis": (1, 0.5, 0.5, 0.5),
                   "Atlas_legs_inner": (2, 0, 0, 0.5), "Atlas_neck": (2, 0.5, 0, 0.5), "Atlas_default_hand": (2, 0, 0.5, 0.5), "Atlas_abdomen": (2, 0.5, 0.5, 0.25), "Atlas_lights": (2, 0.75, 0.5, 0.25)},
        "glow": {}, "shine": {"Atlas_lights": 1}, "detail": {"Atlas_head": 1.6, "Atlas_chest": 1.3},
    },
    "Hunter": {
        "rig": "HV_Rig", "budget": (62000, 25000, 9000), "bones": {**BIPED, "cryo_cannon": "Cannon", "cryo_cannon_barrel": "Barrel", "piston_1": "Forearm", "piston_2": "Forearm"}, "skip": set(), "raw": set(), "objects": {"Turbine": "Turbine"}, "at": {},
        "sheets": {"HV_Torso": (0, 0, 0, 1), "HV_Limbs": (1, 0, 0, 1), "HV_Internals": (2, 0, 0, 1)}, "glow": {}, "shine": {}, "detail": {"HEad": 1.8, "cHEST": 1.5},
    },
    "Leatherback": {
        "rig": "Leatherback_rig", "budget": (60000, 26000, 9000), "soft": True, "levels": 2,
        "bones": {**BIPED, "belly": "Waist", "jaw": "Jaw", "tongue": "Jaw", "tongue.001": "Jaw", "tongue.002": "Jaw", "lip.B": "Jaw", "chin": "Jaw", "chin.001": "Jaw", **{f"palm.{n:02d}": "Hand" for n in (1, 2, 3, 4)}},
        "skip": set(), "raw": set(), "objects": {}, "at": {}, "sheets": {"Leatherback_body": (0, 0, 0, 1), "Leatherback_eyes": (0, 0, 0, 1)}, "glow": {}, "shine": {}, "detail": {"Leatherback_eyes": 0.25},
    },
    "Otachi": {
        "rig": "Otachi_rig", "budget": (62000, 26000, 9000), "soft": True, "levels": 2,
        "bones": {"spine": "Tail4", "spine.001": "Tail3", "spine.007": "Tail2", "spine.002": "Tail1", "spine.003": "Pelvis", "pelvis": "Pelvis", "spine.004": "Waist", "spine.005": "Torso", "spine.006": "Torso", "neck.001": "Neck", "neck.002": "Neck2", "head": "Head",
                  "jaw": "Jaw", "mandible": "Jaw", "tongue.001": "Jaw", "tongue.002": "Jaw", "tongue.003": "Jaw", "shoulder": "Shoulder", "Wing": "UpperArm", "Wing.001": "Forearm", "hand": "Hand", "f_": "Hand",
                  "Wing.002": "WingA", "Wing.002+001": "WingB", "Wing.002+002": "WingC", "w_membrane.001": "WingB", "w_membrane.002": "WingC", "w_membrane.003": "WingA", "w_membrane.004": "Forearm",
                  "thigh": "Thigh", "shin": "Shin", "foot": "Foot", "t_": "Toe"},
        "skip": set(), "raw": set(), "objects": {}, "at_bone": {"Tail1": "DEF-spine.003", "Tail2": "DEF-spine.002", "Tail3": "DEF-spine.007", "Tail4": "DEF-spine.001", "Toe_L": "DEF-t_middle.001.L", "Toe_R": "DEF-t_middle.001.R"}, "at": {},
        "sheets": {"Otachi_body": (0, 0, 0, 1), "Otachi_eyes": (0, 0, 0, 1)}, "glow": {}, "shine": {}, "detail": {"Otachi_eyes": 0.6},
    },
}


def grade(name, sheets, shine):
    """Small corrections after the bake, so paint, bare metal, glass and hide answer light differently."""
    import numpy as np
    clip = lambda v: np.clip(v, 0, 1)
    if name == "Gipsy":
        s = sheets[0]
        c = s["color"]
        paint = clip((c[:, :, 2:3] - c[:, :, :1]) * 7)  # blue plates; scratches down to steel are grey and stay metal
        wear = clip((c.mean(2, keepdims=True) - 0.36) * 4)
        s["metal"][:] = 0.75 * (1 - paint) + (0.22 + 0.4 * wear) * paint
        s["rough"][:] = 0.42 * (1 - paint) + (0.5 - 0.16 * wear) * paint
        t = sheets[1]
        n = t["color"].shape[0] // 2
        fan = t["color"][:n, n:]  # the reactor's fan: lower right quarter, rows run upwards
        lum = fan.max(2, keepdims=True)
        fan[:] = clip(lum * 1.5 + 0.12) * np.array((1.0, 0.3, 0.07), np.float32)
        t["glow"][:n, n:] = clip(lum * 1.6 + 0.1)
        shine.add(1)
    elif name == "Hunter":
        for s in sheets.values():
            s["metal"][:] = s["metal"] * 0.72
            s["rough"][:] = clip(s["rough"] * 0.8 + 0.2)
            c = s["color"]
            s["color"][:] = c * 0.86
        c = sheets[0]["color"]
        hot = clip((c[:, :, :1] - c[:, :, 1:2] * 1.7 - 0.12) * 4)
        sheets[0]["glow"][:] = hot
        shine.add(0)
    elif name == "Atlas":  # enamel, not lacquer: calmer colours, light spread wider
        for s in sheets.values():
            c = s["color"]
            lum = c.mean(2, keepdims=True)
            s["color"][:] = clip((c * 0.8 + lum * 0.2) * 0.92)
            s["rough"][:] = clip(0.3 + 0.7 * s["rough"])
            s["metal"][:] = s["metal"] * 0.6
    elif name == "Striker":
        for s in sheets.values():
            s["rough"][:] = clip(s["rough"] * 0.85)
    elif name in ("Leatherback", "Otachi"):
        s = sheets[0]
        c = s["color"]
        vein = clip((np.minimum(c[:, :, 1:2], c[:, :, 2:3]) - c[:, :, :1] - 0.09) * 6)
        s["glow"][:] = vein
        s["rough"][:] = clip(0.42 + 0.45 * s["rough"])
        shine.add(0)
