"""
TITAN SYNC ALPHA 0.8.0 — Z1 SAFE 15-ZIP EXTRACTOR, SECURITY VERIFIER & ASSET AUDITOR
Strict compliance with AI_SHARED/GEMINI_CITY_ZIPS080.txt:
- Processes ONLY the exact 15 user-provided NY & Shanghai ZIP packs in Downloads
- Verifies ZIP CRC (testzip), blocks Zip-Slip path traversal, absolute paths, symlinks
- Extracts outer AND nested ZIPs into staging_city_zips080/<slug>/ preserving relative structure
- Computes SHA-256 of every archive & extracted file to detect exact duplicates
- NEVER executes any embedded scripts (.py/.bat/.exe/.sh flagged as untrusted & ignored)
- Audits file extensions, textures, MTL/OBJ links, missing MTL cases, license/README provenance
- Writes reports/city_zips080_audit.json
"""

import os
import sys
import json
import hashlib
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOWNLOADS = Path(r"C:\Users\QUANG DUY\Downloads")
STAGING = ROOT / "staging_city_zips080"
AUDIT_JSON = ROOT / "reports" / "city_zips080_audit.json"

# Exact 15 packs from AI_SHARED/GEMINI_CITY_ZIPS080.txt
PACKS = [
    ("ny_times_square",      "NewYork",  "times-square-new-york-city-ny-usa.zip",             "Hero Pilot #1: Times Square intersection, signage, street scale"),
    ("ny_city_base",         "NewYork",  "new-york-city.zip",                                 "City backdrop candidate A (compare vs Manhattan)"),
    ("ny_backstreet",        "NewYork",  "new-york-backstreet.zip",                           "Alleyway, close street facade, fire escape"),
    ("ny_buildings",         "NewYork",  "new-york-buildings.zip",                            "Modular NY buildings replacing placeholders"),
    ("ny_manhattan_bridge",  "NewYork",  "manhattan-bridge-brooklyn-new-york-ny-usa.zip",     "Manhattan Bridge span & waterfront"),
    ("ny_blvd",              "NewYork",  "new-york-blvd.zip",                                 "Boulevard + 2 UDIM image tiles"),
    ("ny_manhattan_base",    "NewYork",  "new-york-city-manhattan.zip",                       "City backdrop candidate B (OBJ without MTL)"),
    ("ny_empire_state",      "NewYork",  "empire-state-building-new-york-city-ny-usa.zip",    "Empire State Building skyline landmark"),
    ("sh_apartments",        "Shanghai", "apartment-buildings-in-central-shanghai.zip",       "Hero Pilot #2: Central Shanghai apartments (OBJ+MTL+PNG)"),
    ("sh_holy_trinity",      "Shanghai", "holy-trinity-church-shanghai.zip",                  "Holy Trinity Church (OBJ+PNG, missing MTL)"),
    ("sh_decimated",         "Shanghai", "shanghai-decimated.zip",                            "Shanghai backdrop candidate A (BLEND vs GLB + 60 JPEGs)"),
    ("sh_fire_signals",      "Shanghai", "vintage-shanghai-fire-station-traffic-signals.zip", "Vintage Shanghai fire station traffic signals (FBX)"),
    ("sh_circuit_2018",      "Shanghai", "shanghai-international-circuit-2018-layout.zip",    "Road/barrier props ONLY (do NOT place racetrack downtown!)"),
    ("sh_crosswalk_signals", "Shanghai", "vintage-shanghai-crosswalk-signals.zip",            "Vintage Shanghai crosswalk signals (FBX)"),
    ("sh_sandboxie",         "Shanghai", "city-shanghai-sandboxie.zip",                       "Shanghai backdrop candidate B (compare style vs decimated)"),
]

SCRIPT_EXTS = {".py", ".bat", ".cmd", ".ps1", ".exe", ".dll", ".sh", ".vbs", ".js"}
MODEL_EXTS = {".blend", ".glb", ".gltf", ".fbx", ".obj", ".dae", ".stl"}
TEX_EXTS = {".png", ".jpg", ".jpeg", ".tga", ".bmp", ".tif", ".tiff", ".webp", ".dds", ".exr"}
DOC_NAMES = ("license", "licence", "readme", "credit", "author", "copyright", "terms")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def safe_extract_zip(zip_path: Path, dest_dir: Path, depth: int = 0) -> dict:
    info = {
        "zip_path": str(zip_path),
        "crc_ok": False,
        "crc_bad_member": None,
        "blocked_entries": [],
        "symlinks_skipped": [],
        "script_files_flagged": [],
        "extracted_count": 0,
        "nested_zips": [],
    }
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest_resolved = dest_dir.resolve()

    with zipfile.ZipFile(zip_path, "r") as zf:
        bad = zf.testzip()
        info["crc_ok"] = (bad is None)
        info["crc_bad_member"] = bad
        if bad is not None:
            return info

        for zi in zf.infolist():
            # Skip directories
            if zi.is_dir():
                continue
            # Detect Unix symlink attribute (0120000 << 16)
            unix_mode = (zi.external_attr >> 16) & 0xF000
            if unix_mode == 0xA000:
                info["symlinks_skipped"].append(zi.filename)
                continue

            # Block Zip-Slip traversal or absolute paths
            norm = zi.filename.replace("\\", "/")
            if norm.startswith("/") or ":" in norm.split("/")[0] or ".." in Path(norm).parts:
                info["blocked_entries"].append(zi.filename)
                continue

            target = (dest_dir / norm).resolve()
            if not str(target).startswith(str(dest_resolved)):
                info["blocked_entries"].append(zi.filename)
                continue

            ext = target.suffix.lower()
            if ext in SCRIPT_EXTS:
                info["script_files_flagged"].append(zi.filename)
                # Do NOT execute; still record and skip extraction of executables/scripts for safety
                continue

            target.parent.mkdir(parents=True, exist_ok=True)
            with zf.open(zi, "r") as src, open(target, "wb") as dst:
                while True:
                    buf = src.read(1024 * 1024)
                    if not buf:
                        break
                    dst.write(buf)
            info["extracted_count"] += 1

            # Recursively extract nested ZIPs safely (max depth 2)
            if ext == ".zip" and depth < 2:
                nested_dir = target.parent / (target.stem + "_unpacked")
                nested_res = safe_extract_zip(target, nested_dir, depth + 1)
                info["nested_zips"].append(nested_res)

    return info


def main():
    STAGING.mkdir(parents=True, exist_ok=True)
    global_hashes = {}
    pack_reports = []
    total_extracted = 0
    all_crc_ok = True

    for slug, city, zip_name, role in PACKS:
        zpath = DOWNLOADS / zip_name
        rep = {
            "slug": slug,
            "city": city,
            "zip_name": zip_name,
            "source_path": str(zpath),
            "role": role,
            "exists": zpath.exists(),
            "zip_bytes": zpath.stat().st_size if zpath.exists() else 0,
            "zip_sha256": None,
            "extraction": None,
            "models": [],
            "textures": [],
            "mtls": [],
            "license_docs": [],
            "license_status": "UNKNOWN_INTERNAL_QA_ONLY",
            "duplicate_files_across_packs": [],
            "total_unpacked_bytes": 0,
        }
        if not zpath.exists():
            all_crc_ok = False
            pack_reports.append(rep)
            continue

        rep["zip_sha256"] = sha256_file(zpath)
        dest = STAGING / slug
        ext_res = safe_extract_zip(zpath, dest, 0)
        rep["extraction"] = ext_res
        if not ext_res["crc_ok"] or any(not n["crc_ok"] for n in ext_res["nested_zips"]):
            all_crc_ok = False

        # Inventory all extracted files
        for p in sorted(dest.rglob("*")):
            if not p.is_file() or p.suffix.lower() == ".zip":
                continue
            rel = str(p.relative_to(ROOT)).replace("\\", "/")
            sz = p.stat().st_size
            rep["total_unpacked_bytes"] += sz
            total_extracted += 1
            fhash = sha256_file(p)
            if fhash in global_hashes:
                rep["duplicate_files_across_packs"].append({"file": rel, "matches": global_hashes[fhash]})
            else:
                global_hashes[fhash] = f"{slug}:{rel}"

            ext = p.suffix.lower()
            low_name = p.name.lower()
            if ext in MODEL_EXTS:
                rep["models"].append({"path": rel, "ext": ext, "bytes": sz, "sha256": fhash[:16]})
            elif ext in TEX_EXTS:
                rep["textures"].append({"path": rel, "ext": ext, "bytes": sz})
            elif ext == ".mtl":
                mtl_txt = p.read_text(encoding="utf-8", errors="ignore")
                rep["mtls"].append({"path": rel, "bytes": sz, "refs": [ln.strip() for ln in mtl_txt.splitlines() if "map_" in ln.lower()]})
            if any(k in low_name for k in DOC_NAMES) and ext in (".txt", ".md", ".pdf", ".html"):
                rep["license_docs"].append(rel)

        if rep["license_docs"]:
            rep["license_status"] = "DOC_FOUND_REVIEW_REQUIRED"

        pack_reports.append(rep)
        print(
            f"[Z1] {slug:22s} | CRC={'OK' if ext_res['crc_ok'] else 'FAIL'} | "
            f"models={len(rep['models'])} tex={len(rep['textures'])} mtl={len(rep['mtls'])} "
            f"nested={len(ext_res['nested_zips'])} bytes={rep['total_unpacked_bytes']/(1024*1024):.1f}MB"
        )

    out = {
        "packs_expected": 15,
        "packs_found": sum(1 for r in pack_reports if r["exists"]),
        "all_crc_ok": all_crc_ok,
        "total_extracted_files": total_extracted,
        "staging_dir": str(STAGING).replace("\\", "/"),
        "packs": pack_reports,
    }
    AUDIT_JSON.parent.mkdir(parents=True, exist_ok=True)
    AUDIT_JSON.write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(f"Z1_EXTRACT_AUDIT_DONE: {out['packs_found']}/15 packs | all_crc_ok={all_crc_ok} | files={total_extracted} | json={AUDIT_JSON}")


if __name__ == "__main__":
    main()
