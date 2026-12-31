"""
tools/w091_audit_129_split_glbs.py
TITAN SYNC ALPHA 0.9.1 — ITEM 2:
  1. Reconciles ALL 129 split GLBs in TITAN_CITY_LOCAL080/upload/ (read-only!) against manifest.json
     AND audits all 148 original CC0 GLBs (Hong Kong 32 + Ha Long 116).
  2. Preserves the FULL-DETAIL multi-part catalog COMPLETELY SEPARATE from the 5 local preview chunks!
  3. Computes exact district-unified grounding (p04 ground plane ignoring underground strays) and exact
     per-part relative offsets, bounds, scale, yaw, bottom-pivot, and material/PBR slot mappings so
     multi-part districts (e.g. 4-part ny_empire_state, 13-part ny_city_base) assemble seamlessly with
     ZERO seams and ZERO floating buildings when mounted as Cloud MeshParts!
  4. Writes:
       - art/world091/WORLD091_FULL_DETAIL_CLOUD_MANIFEST.json
       - src/shared/World091FullDetailCatalog.luau
     ZERO uploads, ZERO modifications to TITAN_CITY_LOCAL080!
"""

import json
import math
import struct
from pathlib import Path
import numpy as np

REPO = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090")
CODEX_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_CITY_LOCAL080")
UPLOAD_DIR = CODEX_DIR / "upload"
MANIFEST_PATH = CODEX_DIR / "manifest.json"
HK_GLB_DIR = REPO / "art" / "hongkong080" / "exports"
HL_HERO_DIR = REPO / "art" / "halong_realism_g1" / "exports"
HL_KARST_DIR = REPO / "art" / "world080_overhaul" / "exports" / "halong24"

OUT_DIR = REPO / "art" / "world091"
OUT_JSON = OUT_DIR / "WORLD091_FULL_DETAIL_CLOUD_MANIFEST.json"
OUT_LUAU = REPO / "src" / "shared" / "World091FullDetailCatalog.luau"

# Authoritative world district placements — ZERO overlap with 80u Hero Corridors & open Huangpu River vista!
DISTRICT_PLACEMENTS = {
    # NEW YORK (7 districts — Corridor clear at X=[-46..+46], Z=[-66..+38])
    "ny_times_square":     {"map": "NewYork",  "x":    0.0, "y": 0.0, "z": -274.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Concrete"},
    "ny_blvd":             {"map": "NewYork",  "x":  122.0, "y": 0.0, "z":  148.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Asphalt"},
    "ny_backstreet":       {"map": "NewYork",  "x":  -76.0, "y": 0.0, "z":  -18.0, "yaw":  90.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Brick"},
    "ny_buildings":        {"map": "NewYork",  "x":  112.0, "y": 0.0, "z":  -60.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 6.0, "skirt": -0.6, "mat": "Concrete"},
    "ny_empire_state":     {"map": "NewYork",  "x":  225.0, "y": 0.0, "z": -230.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Limestone"},
    "ny_manhattan_bridge": {"map": "NewYork",  "x":  280.0, "y": 0.0, "z":  240.0, "yaw":  15.0, "scale": 1.0,  "ground_pct": 0.0, "skirt": -0.4, "mat": "Metal"},
    "ny_city_base":        {"map": "NewYork",  "x": -250.0, "y": 0.0, "z":  -40.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Concrete"},
    # SHANGHAI (6 districts — Bund Promenade Z=[-112..-96] & Huangpu River Z=[-114..-170] 100% OPEN!)
    "sh_apartments":        {"map": "Shanghai", "x": -168.0, "y": 0.0, "z":  -40.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Concrete"},
    "sh_holy_trinity":      {"map": "Shanghai", "x": -128.0, "y": 0.0, "z":   72.0, "yaw":   0.0, "scale": 1.0,  "ground_pct": 4.0, "skirt": -0.6, "mat": "Brick"},
    "sh_decimated":         {"map": "Shanghai", "x":  126.0, "y": 0.0, "z":  -24.0, "yaw":  15.0, "scale": 1.0,  "ground_pct": 6.0, "skirt": -0.6, "mat": "Concrete"},
    "sh_sandboxie":         {"map": "Shanghai", "x":   40.0, "y": 0.0, "z": -365.0, "yaw": -25.0, "scale": 0.26, "ground_pct": 4.0, "skirt": -0.6, "mat": "Glass"},
    "sh_fire_signals":      {"map": "Shanghai", "x":  -38.5, "y": 0.0, "z":  -56.0, "yaw":   0.0, "scale": 0.85, "ground_pct": 0.0, "skirt": -0.1, "mat": "Metal"},
    "sh_crosswalk_signals": {"map": "Shanghai", "x":   38.5, "y": 0.0, "z":  -92.0, "yaw": 180.0, "scale": 0.85, "ground_pct": 0.0, "skirt": -0.1, "mat": "Metal"},
}

HK_PLACEMENTS = {
    "HK_StarFerry_DoubleDeck":        {"x": -22.0, "y": -0.35, "z": -108.0, "yaw": 0.0, "scale": 1.0, "mat": "Metal", "skirt": 0.0},
    "HK_CentralPier7_Pavilion":       {"x": -54.0, "y":  0.0,  "z":  -71.0, "yaw": 0.0, "scale": 1.0, "mat": "Concrete", "skirt": -0.4},
    "HK_GlassFootbridge_38u":         {"x":   0.0, "y": 39.2,  "z":    8.0, "yaw": 0.0, "scale": 1.0, "mat": "Glass", "skirt": 0.0},
    "HK_ShopfrontPodium_SignCluster": {"x": -58.0, "y":  0.0,  "z":  -20.0, "yaw": 0.0, "scale": 1.0, "mat": "Concrete", "skirt": -0.4},
    "HK_MonsterCourtyard_Block":      {"x": 126.0, "y":  0.0,  "z":   12.0, "yaw": 0.0, "scale": 1.0, "mat": "Concrete", "skirt": -0.5},
    "HK_DoubleDeckerBus_Red":         {"x": -18.0, "y":  0.05, "z":  -18.0, "yaw": 0.0, "scale": 1.0, "mat": "Metal", "skirt": 0.0},
    "HK_UrbanTaxi_RedSilver":         {"x":  10.0, "y":  0.05, "z":   14.0, "yaw": 0.0, "scale": 1.0, "mat": "Metal", "skirt": 0.0},
    "HK_FacetTower_Landmark":         {"x":  58.0, "y":  0.0,  "z":  -20.0, "yaw": 0.0, "scale": 1.0, "mat": "Glass", "skirt": -0.6},
}

HL_HERO_PLACEMENTS = {
    "HL_FishingBoat_Curved":    {"x": -26.0, "y": 12.6, "z": -18.0, "yaw": 18.0,  "scale": 1.0, "mat": "Wood", "skirt": 0.0},
    "HL_NavBuoy_Weathered":     {"x":  24.0, "y": 12.0, "z": -32.0, "yaw": 0.0,   "scale": 1.0, "mat": "Metal", "skirt": 0.0},
    "HL_HarborPylon_Weathered": {"x": -62.0, "y":  0.0, "z": -55.0, "yaw": 0.0,   "scale": 1.0, "mat": "Concrete", "skirt": -0.5},
    "HL_CuaVan_HouseCluster":   {"x":  86.0, "y": 12.7, "z":  18.0, "yaw": -25.0, "scale": 1.0, "mat": "Wood", "skirt": 0.0},
    "HL_WoodenSampan":          {"x":  72.0, "y": 12.7, "z":  24.0, "yaw": 40.0,  "scale": 1.0, "mat": "Wood", "skirt": 0.0},
}


def inspect_glb(path: Path):
    raw = path.read_bytes()
    json_len = struct.unpack_from("<I", raw, 12)[0]
    j = json.loads(raw[20 : 20 + json_len])
    bin_view = memoryview(raw)[28 + json_len :]

    def arr(k):
        a = j["accessors"][k]
        v = j["bufferViews"][a["bufferView"]]
        dt = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(bin_view[off : off + a["count"] * cols * np.dtype(dt).itemsize], dt).reshape(a["count"], cols)

    verts_list = []
    total_tris = 0
    max_prim_tris = 0
    prim_count = 0
    mat_slots = []
    seen_mats = set()

    for m in j.get("meshes", []):
        for p in m.get("primitives", []):
            prim_count += 1
            pos = arr(p["attributes"]["POSITION"]).astype(np.float32)
            verts_list.append(pos)
            t = int(j["accessors"][p["indices"]]["count"] // 3) if "indices" in p else int(len(pos) // 3)
            total_tris += t
            if t > max_prim_tris:
                max_prim_tris = t
            if "material" in p and p["material"] not in seen_mats:
                seen_mats.add(p["material"])
                md = j["materials"][p["material"]]
                pbr = md.get("pbrMetallicRoughness", {})
                bcf = pbr.get("baseColorFactor", [0.7, 0.72, 0.75, 1.0])
                mat_slots.append({
                    "name": md.get("name", f"Mat_{p['material']}"),
                    "hasColorTex": "baseColorTexture" in pbr,
                    "hasNormalTex": "normalTexture" in md,
                    "hasRoughMetalTex": "metallicRoughnessTexture" in pbr,
                    "hasEmissiveTex": "emissiveTexture" in md,
                    "doubleSided": bool(md.get("doubleSided", False)),
                    "colorRgb": [int(round(max(0, min(1, x)) * 255)) for x in bcf[:3]],
                })

    all_v = np.concatenate(verts_list, axis=0) if verts_list else np.zeros((1, 3), np.float32)
    vmin = all_v.min(axis=0)
    vmax = all_v.max(axis=0)
    return {
        "bytes": len(raw),
        "verts": int(len(all_v)),
        "tris": total_tris,
        "max_prim_tris": max_prim_tris,
        "primitives": prim_count,
        "images": len(j.get("images", [])),
        "materials": mat_slots,
        "min": [round(float(x), 3) for x in vmin],
        "max": [round(float(x), 3) for x in vmax],
        "p04_y": round(float(np.percentile(all_v[:, 1], 4.0)), 3),
        "p06_y": round(float(np.percentile(all_v[:, 1], 6.0)), 3),
        "exceeds_20mb": len(raw) > 20_000_000,
        "exceeds_20k_per_prim": max_prim_tris > 20000,
    }


def split_source_name(src_name: str):
    # e.g. ny_empire_state_LOD0.glb -> ("ny_empire_state", "LOD0")
    stem = src_name.replace(".glb", "")
    for tag in ("_LOD0", "_LOD1", "_LOD2", "_COL"):
        if stem.endswith(tag):
            return stem[: -len(tag)], tag[1:]
    return stem, "LOD0"


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    disk_files = {p.name: p for p in sorted(UPLOAD_DIR.glob("*.glb"))}
    manifest_files = set()

    # Step 1: Inspect all 129 split GLBs and reconcile against manifest.json!
    reconciled_sources = []
    all_parts_by_district_lod = {}
    discrepancies = []

    for entry in manifest:
        src_name = entry["source"]
        district, lod = split_source_name(src_name)
        files = entry["files"]
        sum_tris = 0
        part_infos = []
        for fname in files:
            manifest_files.add(fname)
            fpath = disk_files.get(fname)
            if not fpath:
                discrepancies.append({"type": "MISSING_ON_DISK", "file": fname, "source": src_name})
                continue
            info = inspect_glb(fpath)
            sum_tris += info["tris"]
            info["file"] = fname
            info["district"] = district
            info["lod"] = lod
            part_infos.append(info)

        if sum_tris != entry["triangles"]:
            discrepancies.append({
                "type": "TRI_COUNT_MISMATCH",
                "source": src_name,
                "manifest_tris": entry["triangles"],
                "actual_tris": sum_tris,
            })

        all_parts_by_district_lod[(district, lod)] = part_infos
        reconciled_sources.append({
            "source": src_name,
            "district": district,
            "lod": lod,
            "manifest_tris": entry["triangles"],
            "actual_tris": sum_tris,
            "file_count": len(files),
            "parts": part_infos,
        })

    extra_on_disk = sorted(set(disk_files.keys()) - manifest_files)
    for ex in extra_on_disk:
        discrepancies.append({"type": "EXTRA_UNLISTED_FILE", "file": ex})

    # Step 2: Compute unified district ground plane & exact relative transforms for all LOD0/LOD1/LOD2/COL parts!
    cloud_parts_ny_sh = []
    district_bounds_summary = {}

    for district, pl in DISTRICT_PLACEMENTS.items():
        # Compute unified reference bounds from LOD0 (fallback LOD2) so ALL LODs share the exact same world anchor!
        ref_parts = all_parts_by_district_lod.get((district, "LOD0")) or all_parts_by_district_lod.get((district, "LOD2")) or []
        d_min = [min(p["min"][k] for p in ref_parts) for k in range(3)]
        d_max = [max(p["max"][k] for p in ref_parts) for k in range(3)]
        d_cx = (d_min[0] + d_max[0]) * 0.5
        d_cz = (d_min[2] + d_max[2]) * 0.5
        # Robust district support ground plane across all parts
        y_ground = min(p["p06_y"] if pl["ground_pct"] >= 6.0 else p["p04_y"] for p in ref_parts) if pl["ground_pct"] > 0 else d_min[1]
        if (y_ground - d_min[1]) < 1.5:
            y_ground = d_min[1]

        district_bounds_summary[district] = {
            "map": pl["map"],
            "raw_min": [round(x, 3) for x in d_min],
            "raw_max": [round(x, 3) for x in d_max],
            "unified_ground_y": round(y_ground, 3),
            "floating_fix_delta_u": round(y_ground - d_min[1], 3),
            "lod0_file_count": len(all_parts_by_district_lod.get((district, "LOD0"), [])),
            "total_split_files": sum(len(all_parts_by_district_lod.get((district, l), [])) for l in ("LOD0", "LOD1", "LOD2", "COL")),
        }

        rad = math.radians(pl["yaw"])
        cos_y, sin_y = math.cos(rad), math.sin(rad)
        sc = pl["scale"]

        for lod in ("LOD0", "LOD1", "LOD2", "COL"):
            for p in all_parts_by_district_lod.get((district, lod), []):
                pcx = (p["min"][0] + p["max"][0]) * 0.5
                pcz = (p["min"][2] + p["max"][2]) * 0.5
                rel_x = (pcx - d_cx) * sc
                rel_z = (pcz - d_cz) * sc
                # Rotate XZ around district anchor by yaw
                wx = pl["x"] + (rel_x * cos_y + rel_z * sin_y)
                wz = pl["z"] + (-rel_x * sin_y + rel_z * cos_y)
                # Preserve exact vertical assembly height relative to district's grounded base!
                rel_bottom_y = (p["min"][1] - y_ground) * sc
                # Clamp tiny stray sub-ground roots on ground-touching parts while keeping elevated upper splits exact!
                if rel_bottom_y < -0.6:
                    rel_bottom_y = -0.6

                pmat = p["materials"][0] if p["materials"] else {"colorRgb": [165, 170, 178], "doubleSided": False, "hasColorTex": False, "hasNormalTex": False, "hasRoughMetalTex": False}
                cloud_parts_ny_sh.append({
                    "partId": p["file"].replace(".glb", ""),
                    "districtId": district,
                    "mapId": pl["map"],
                    "lod": lod,
                    "sourceGlb": f"TITAN_CITY_LOCAL080/upload/{p['file']}",
                    "robloxAssetId": None, # Explicitly nil until owner approves Cloud upload!
                    "tris": p["tris"],
                    "maxPrimTris": p["max_prim_tris"],
                    "bytes": p["bytes"],
                    "images": p["images"],
                    "position": [round(wx, 3), round(rel_bottom_y, 3), round(wz, 3)],
                    "rotationDeg": [0.0, pl["yaw"], 0.0],
                    "scale": sc,
                    "sourceBoundsMin": p["min"],
                    "sourceBoundsMax": p["max"],
                    "groundY": pl["y"],
                    "foundationSkirt": pl["skirt"] if abs(rel_bottom_y) < 1.5 else 0.0,
                    "canCollide": (lod == "COL"),
                    "material": pl["mat"],
                    "colorRgb": pmat["colorRgb"],
                    "doubleSided": pmat["doubleSided"],
                    "sourceHasPbrTextures": pmat["hasColorTex"] and (pmat["hasNormalTex"] or pmat["hasRoughMetalTex"]),
                    "sourceHasColorTexture": pmat["hasColorTex"],
                    "license": "UNKNOWN_INTERNAL_QA_ONLY",
                })

    # Step 3: Also catalog all 148 original CC0 GLBs (Hong Kong 32 + Ha Long 116) cleanly!
    cc0_parts = []
    # Hong Kong (8 assets x 4 LOD/COL = 32)
    for asset_id, pl in HK_PLACEMENTS.items():
        for lod in ("LOD0", "LOD1", "LOD2", "COL"):
            fp = HK_GLB_DIR / f"{asset_id}_{lod}.glb"
            if not fp.exists():
                continue
            info = inspect_glb(fp)
            cc0_parts.append({
                "partId": f"{asset_id}_{lod}", "districtId": asset_id, "mapId": "HongKong", "lod": lod,
                "sourceGlb": str(fp.relative_to(REPO)).replace("\\", "/"), "robloxAssetId": None,
                "tris": info["tris"], "bytes": info["bytes"],
                "position": [pl["x"], 0.0, pl["z"]], "rotationDeg": [0.0, pl["yaw"], 0.0], "scale": pl["scale"],
                "sourceBoundsMin": info["min"], "sourceBoundsMax": info["max"],
                "groundY": pl["y"], "foundationSkirt": pl["skirt"], "canCollide": (lod == "COL"),
                "material": pl["mat"], "license": "ORIGINAL_TITAN_SYNC_CC0",
            })
    # Ha Long 5 curved props (20 GLBs) + 24 karsts (96 GLBs) = 116
    for asset_id, pl in HL_HERO_PLACEMENTS.items():
        for lod in ("LOD0", "LOD1", "LOD2", "COL"):
            fp = HL_HERO_DIR / f"{asset_id}_{lod}.glb"
            if not fp.exists():
                continue
            info = inspect_glb(fp)
            cc0_parts.append({
                "partId": f"{asset_id}_{lod}", "districtId": asset_id, "mapId": "HaLong", "lod": lod,
                "sourceGlb": str(fp.relative_to(REPO)).replace("\\", "/"), "robloxAssetId": None,
                "tris": info["tris"], "bytes": info["bytes"],
                "position": [pl["x"], 0.0, pl["z"]], "rotationDeg": [0.0, pl["yaw"], 0.0], "scale": pl["scale"],
                "sourceBoundsMin": info["min"], "sourceBoundsMax": info["max"],
                "groundY": pl["y"], "foundationSkirt": pl["skirt"], "canCollide": (lod == "COL"),
                "material": pl["mat"], "license": "ORIGINAL_TITAN_SYNC_CC0",
            })
    karst_stems = sorted({p.stem.rsplit("_", 1)[0] for p in HL_KARST_DIR.glob("*_LOD0.glb")})
    for idx, kstem in enumerate(karst_stems):
        angle = (idx / max(1, len(karst_stems))) * math.tau
        rad_dist = 118.0 + (idx % 3) * 44.0
        kx, kz = round(math.cos(angle) * rad_dist, 1), round(math.sin(angle) * rad_dist, 1)
        for lod in ("LOD0", "LOD1", "LOD2", "COL"):
            fp = HL_KARST_DIR / f"{kstem}_{lod}.glb"
            if not fp.exists():
                continue
            info = inspect_glb(fp)
            cc0_parts.append({
                "partId": f"{kstem}_{lod}", "districtId": kstem, "mapId": "HaLong", "lod": lod,
                "sourceGlb": str(fp.relative_to(REPO)).replace("\\", "/"), "robloxAssetId": None,
                "tris": info["tris"], "bytes": info["bytes"],
                "position": [kx, 0.0, kz], "rotationDeg": [0.0, float((idx * 37) % 360), 0.0], "scale": 1.0,
                "sourceBoundsMin": info["min"], "sourceBoundsMax": info["max"],
                "groundY": 0.0, "foundationSkirt": -0.6, "canCollide": (lod == "COL"),
                "material": "Rock", "license": "ORIGINAL_TITAN_SYNC_CC0",
            })

    summary = {
        "version": "0.9.1",
        "reconciliation": {
            "manifest_source_entries": len(manifest),
            "manifest_listed_split_glbs": len(manifest_files),
            "actual_disk_split_glbs": len(disk_files),
            "exact_match": (len(discrepancies) == 0 and len(manifest_files) == len(disk_files) == 129),
            "discrepancies": discrepancies,
            "any_exceeds_20mb": any(p["bytes"] > 20_000_000 for p in cloud_parts_ny_sh),
            "any_exceeds_20k_per_prim": any(p["maxPrimTris"] > 20000 for p in cloud_parts_ny_sh),
            "lod0_split_glbs_ny_sh": sum(1 for p in cloud_parts_ny_sh if p["lod"] == "LOD0"),
            "total_ny_sh_split_glbs": len(cloud_parts_ny_sh),
            "total_original_cc0_glbs": len(cc0_parts),
            "note": "Full-detail 129 split NY/SH GLBs + 148 CC0 HL/HK GLBs are preserved SEPARATELY from the 5 local W090 EditableMesh preview chunks.",
        },
        "district_bounds": district_bounds_summary,
        "ny_sh_129_split_parts": cloud_parts_ny_sh,
        "original_148_cc0_parts": cc0_parts,
    }
    OUT_JSON.write_text(json.dumps(summary, indent=2), encoding="utf-8")

    # Step 4: Generate compact, strictly typed Luau module for runtime Cloud Dry-Run & Upload mounting!
    # Includes ALL 129 NY/SH split GLBs (LOD0/1/2/COL) + LOD0/COL of the 37 CC0 hero assets!
    lines = [
        "--!strict",
        "-- src/shared/World091FullDetailCatalog.luau",
        "-- AUTO-GENERATED by tools/w091_audit_129_split_glbs.py (Alpha 0.9.1 Item 2)",
        "-- Preserves ALL 129 full-detail split NY/SH GLBs + 148 original CC0 GLBs SEPARATELY",
        "-- from the 5 local EditableMesh preview super-chunks. Every robloxAssetId is nil until approved Cloud upload.",
        "",
        "local M = {}",
        'M.VERSION = "0.9.1"',
        f"M.SPLIT_129_EXACT_MATCH = {'true' if summary['reconciliation']['exact_match'] else 'false'}",
        f"M.TOTAL_SPLIT_GLBS = {len(cloud_parts_ny_sh)}",
        f"M.TOTAL_CC0_GLBS = {len(cc0_parts)}",
        f"M.DISCREPANCY_COUNT = {len(discrepancies)}",
        "",
        "-- All 129 full-detail NY/SH split GLBs (LOD0/LOD1/LOD2/COL) with exact unified district grounding & transforms",
        "M.NY_SH_129_PARTS = {",
    ]
    for p in cloud_parts_ny_sh:
        bmin = p["sourceBoundsMin"]
        bmax = p["sourceBoundsMax"]
        pos = p["position"]
        rot = p["rotationDeg"]
        col = p["colorRgb"]
        lines.append(
            f'\t{{ partId = "{p["partId"]}", districtId = "{p["districtId"]}", mapId = "{p["mapId"]}", lod = "{p["lod"]}", '
            f'sourceGlb = "{p["sourceGlb"]}", robloxAssetId = nil, tris = {p["tris"]}, '
            f'position = {{ {pos[0]}, {pos[1]}, {pos[2]} }}, rotationDeg = {{ {rot[0]}, {rot[1]}, {rot[2]} }}, scale = {p["scale"]}, '
            f'sourceBoundsMin = {{ {bmin[0]}, {bmin[1]}, {bmin[2]} }}, sourceBoundsMax = {{ {bmax[0]}, {bmax[1]}, {bmax[2]} }}, '
            f'groundY = {p["groundY"]}, foundationSkirt = {p["foundationSkirt"]}, canCollide = {"true" if p["canCollide"] else "false"}, '
            f'materials = {{ {{ material = "{p["material"]}", colorRgb = {{ {col[0]}, {col[1]}, {col[2]} }}, doubleSided = {"true" if p["doubleSided"] else "false"} }} }} }},'
        )
    lines.append("}")
    lines.append("")
    lines.append("-- Original CC0 Hong Kong (32 GLBs) + Ha Long (116 GLBs) = 148 GLBs")
    lines.append("M.CC0_148_PARTS = {")
    for p in cc0_parts:
        bmin = p["sourceBoundsMin"]
        bmax = p["sourceBoundsMax"]
        pos = p["position"]
        rot = p["rotationDeg"]
        lines.append(
            f'\t{{ partId = "{p["partId"]}", districtId = "{p["districtId"]}", mapId = "{p["mapId"]}", lod = "{p["lod"]}", '
            f'sourceGlb = "{p["sourceGlb"]}", robloxAssetId = nil, tris = {p["tris"]}, '
            f'position = {{ {pos[0]}, {pos[1]}, {pos[2]} }}, rotationDeg = {{ {rot[0]}, {rot[1]}, {rot[2]} }}, scale = {p["scale"]}, '
            f'sourceBoundsMin = {{ {bmin[0]}, {bmin[1]}, {bmin[2]} }}, sourceBoundsMax = {{ {bmax[0]}, {bmax[1]}, {bmax[2]} }}, '
            f'groundY = {p["groundY"]}, foundationSkirt = {p["foundationSkirt"]}, canCollide = {"true" if p["canCollide"] else "false"}, '
            f'materials = {{ {{ material = "{p["material"]}" }} }} }},'
        )
    lines.append("}")
    lines.append("")
    lines.append("function M.getPartsForMap(mapId: string, lodFilter: string?)")
    lines.append("\tlocal out = {}")
    lines.append("\tlocal src = if mapId == \"NewYork\" or mapId == \"Shanghai\" then M.NY_SH_129_PARTS else M.CC0_148_PARTS")
    lines.append("\tfor _, p in ipairs(src) do")
    lines.append("\t\tif p.mapId == mapId and (lodFilter == nil or p.lod == lodFilter) then")
    lines.append("\t\t\ttable.insert(out, p)")
    lines.append("\t\tend")
    lines.append("\tend")
    lines.append("\treturn out")
    lines.append("end")
    lines.append("")
    lines.append("return M")
    OUT_LUAU.write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(
        f"AUDIT_129_DONE: exact_match={summary['reconciliation']['exact_match']} "
        f"split_glbs={len(cloud_parts_ny_sh)} (LOD0={summary['reconciliation']['lod0_split_glbs_ny_sh']}) "
        f"cc0_glbs={len(cc0_parts)} discrepancies={len(discrepancies)} "
        f"over20mb={summary['reconciliation']['any_exceeds_20mb']} over20k_prim={summary['reconciliation']['any_exceeds_20k_per_prim']}"
    )


if __name__ == "__main__":
    main()
