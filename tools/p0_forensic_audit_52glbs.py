import json
import struct
from pathlib import Path

import numpy as np

SRC_GLB_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\city_zips080\exports")
CODEX_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_CITY_LOCAL080")
OUT_JSON = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090\art\world090\p0_52glb_forensic_audit.json")


def load_glb(path: Path):
    b = path.read_bytes()
    n = struct.unpack_from("<I", b, 12)[0]
    j = json.loads(b[20 : 20 + n])
    return j, memoryview(b)[28 + n :]


def raw_bv(j, b, k):
    v = j["bufferViews"][k]
    i = v.get("byteOffset", 0)
    return b[i : i + v["byteLength"]]


def arr_acc(j, b, k):
    a = j["accessors"][k]
    dt = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
    cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    return np.frombuffer(
        raw_bv(j, b, a["bufferView"]), dt, offset=a.get("byteOffset", 0), count=a["count"] * cols
    ).reshape(a["count"], cols)


def main():
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    glbs = sorted(SRC_GLB_DIR.rglob("*.glb"))
    print(f"Found {len(glbs)} source GLBs in {SRC_GLB_DIR}")

    total_tris = 0
    total_glb_bytes = 0
    records = []
    anomalies = []

    for path in glbs:
        j, b = load_glb(path)
        verts_all = []
        tris = 0
        has_uv = False
        has_norm = False
        node_transforms = 0
        for n in j.get("nodes", []):
            if set(n.keys()) & {"matrix", "scale", "rotation", "translation"}:
                node_transforms += 1
            if "mesh" not in n:
                continue
            for p in j["meshes"][n["mesh"]]["primitives"]:
                pos = arr_acc(j, b, p["attributes"]["POSITION"])
                verts_all.append(pos)
                if "TEXCOORD_0" in p["attributes"]:
                    has_uv = True
                if "NORMAL" in p["attributes"]:
                    has_norm = True
                if "indices" in p:
                    tris += j["accessors"][p["indices"]]["count"] // 3
                else:
                    tris += len(pos) // 3

        xyz = np.concatenate(verts_all, axis=0) if verts_all else np.zeros((1, 3), dtype=np.float32)
        vmin = xyz.min(axis=0)
        vmax = xyz.max(axis=0)
        size = vmax - vmin
        # Percentile Y to detect stray sub-ground vertices that make buildings FLOAT when grounded by min(Y)!
        y_p01 = float(np.percentile(xyz[:, 1], 1.0))
        y_p05 = float(np.percentile(xyz[:, 1], 5.0))
        y_p50 = float(np.percentile(xyz[:, 1], 50.0))
        y_min = float(vmin[1])
        float_gap_p05 = round(y_p05 - y_min, 3)

        # Check int16 * 32 overflow risk (CODEX lite.py uses coords * 32 -> int16 max +-1023.96!)
        centered = xyz - np.array([(vmin[0] + vmax[0]) * 0.5, vmin[1], (vmin[2] + vmax[2]) * 0.5])
        max_abs = float(np.abs(centered).max())
        int16_overflow = max_abs > 1023.5

        # Texture memory
        tex_count = len(j.get("images", []))
        tex_bytes = sum(j["bufferViews"][im["bufferView"]]["byteLength"] for im in j.get("images", []) if "bufferView" in im)

        total_tris += tris
        total_glb_bytes += path.stat().st_size

        issues = []
        if int16_overflow:
            issues.append(f"INT16_OVERFLOW_IN_LITE_PY(maxAbs={max_abs:.1f}>1023.5)")
        if float_gap_p05 > 3.5 and "LOD" in path.name:
            issues.append(f"STRAY_LOW_VERTEX_FLOATING_RISK(y_p05-y_min={float_gap_p05:.2f}u)")
        if abs(y_min) > 2.0 and "LOD" in path.name:
            issues.append(f"NONZERO_GROUND_Y(y_min={y_min:.2f}u)")
        if tris > 20000 and "LOD2" in path.name:
            issues.append(f"HEAVY_LOD2({tris}_tris>20k_Roblox_MeshPart_cap)")
        if tex_bytes > 15_000_000:
            issues.append(f"OVERSIZED_TEX({tex_bytes/1e6:.1f}MB)")
        if not has_uv and "COL" not in path.name:
            issues.append("NO_UV")
        if node_transforms > 0:
            issues.append(f"UNAPPLIED_NODE_TRANSFORMS({node_transforms})")

        rec = {
            "file": path.name,
            "bytes": path.stat().st_size,
            "tris": tris,
            "verts": int(len(xyz)),
            "has_uv": has_uv,
            "has_normal": has_norm,
            "node_transforms": node_transforms,
            "bbox_min": [round(float(x), 2) for x in vmin],
            "bbox_max": [round(float(x), 2) for x in vmax],
            "bbox_size": [round(float(x), 2) for x in size],
            "y_min": round(y_min, 2),
            "y_p01": round(y_p01, 2),
            "y_p05": round(y_p05, 2),
            "y_p50": round(y_p50, 2),
            "float_gap_p05": float_gap_p05,
            "max_abs_centered": round(max_abs, 2),
            "int16_overflow_at_32x": int16_overflow,
            "textures": tex_count,
            "texture_bytes": tex_bytes,
            "issues": issues,
        }
        records.append(rec)
        if issues and ("LOD0" in path.name or "LOD2" in path.name):
            anomalies.append((path.name, tris, rec["bbox_size"], issues))

    # Also inspect TITAN_CITY_LOCAL080/*.bin files to confirm actual quantized bounds
    codex_bins = []
    for bp in sorted(CODEX_DIR.glob("*.bin")):
        raw = bp.read_bytes()
        n = struct.unpack_from("<I", raw, 0)[0]
        vbuf = np.frombuffer(raw, dtype="<i2", offset=4, count=n * 4).reshape(n, 4)
        xyz_b = vbuf[:, :3].astype(np.float32) / 32.0
        tcnt = (len(raw) - (4 + n * 8)) // 6
        bmin = xyz_b.min(axis=0)
        bmax = xyz_b.max(axis=0)
        bsize = bmax - bmin
        yp05 = float(np.percentile(xyz_b[:, 1], 5.0))
        codex_bins.append({
            "bin": bp.name,
            "bytes": len(raw),
            "verts": int(n),
            "tris": int(tcnt),
            "min": [round(float(x), 2) for x in bmin],
            "max": [round(float(x), 2) for x in bmax],
            "size": [round(float(x), 2) for x in bsize],
            "y_p05": round(yp05, 2),
        })

    out = {
        "source_glb_count": len(glbs),
        "total_source_tris": total_tris,
        "total_source_bytes": total_glb_bytes,
        "records": records,
        "codex_bins": codex_bins,
    }
    OUT_JSON.write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(f"TOTAL_GLBS={len(glbs)} TOTAL_TRIS={total_tris:,} TOTAL_MB={total_glb_bytes/1e6:.2f}")
    print("=== KEY ANOMALIES (LOD0/LOD2) ===")
    for name, tr, sz, iss in anomalies:
        print(f"  {name:32s} tris={tr:7d} size={str(sz):24s} -> {', '.join(iss)}")
    print("=== CODEX BIN BOUNDS ===")
    for cb in codex_bins:
        print(f"  {cb['bin']:26s} v={cb['verts']:5d} t={cb['tris']:5d} min={cb['min']} max={cb['max']} y_p05={cb['y_p05']}")


if __name__ == "__main__":
    main()
