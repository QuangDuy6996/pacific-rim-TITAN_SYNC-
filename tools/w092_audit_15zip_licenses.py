r"""
tools/w092_audit_15zip_licenses.py
Read-only forensic license, author, copyright & provenance scanner for all 15 NY/SH ZIP archives
in C:\Users\QUANG DUY\Downloads.
Never modifies Downloads, never executes scripts inside ZIPs, keeps HOLD on any archive lacking verifiable license evidence.
"""

import hashlib
import json
import re
import struct
import zipfile
from pathlib import Path

DL = Path(r"C:\Users\QUANG DUY\Downloads")
REPO = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD090")
OUT_JSON = REPO / "art" / "world092" / "NY_SH_15ZIP_LICENSE_AUDIT.json"

ZIPS_15 = [
    ("ny_times_square",      "NewYork",  "times-square-new-york-city-ny-usa.zip",          "Original modular Times Square hero corridor (HeroCorridor091 + CC0 Poly Haven urban glass/asphalt PBR + custom Blender 5.3 Art-Deco/LED modular towers)"),
    ("ny_city_base",         "NewYork",  "new-york-city.zip",                              "Original Blender 5.3 Manhattan skyline backdrop kit (art/world050_cities + WorldNewYork modular perimeter towers + CC0 concrete/glass PBR)"),
    ("ny_backstreet",        "NewYork",  "new-york-backstreet.zip",                        "Original Blender 5.3 NYC brick tenement & fire-escape kit + Poly Haven CC0 red_brick_03 & asphalt PBR"),
    ("ny_buildings",         "NewYork",  "new-york-buildings.zip",                         "Original Blender 5.3 modular midtown facade blocks (4 architectural styles: Art Deco, Glass Curtain, Limestone, Brick) + CC0 PBR"),
    ("ny_manhattan_bridge",  "NewYork",  "manhattan-bridge-brooklyn-new-york-ny-usa.zip",  "Original Blender 5.3 suspension bridge kit (steel towers, catenary cables, deck truss) + CC0 weathered metal PBR"),
    ("ny_blvd",              "NewYork",  "new-york-blvd.zip",                              "Original HeroCorridor091 NYC boulevard (sidewalks, crosswalks, traffic gantries, yellow cabs, MTA bus) + Poly Haven CC0 asphalt PBR"),
    ("ny_manhattan_base",    "NewYork",  "new-york-city-manhattan.zip",                    "ALREADY EXCLUDED (overlaps ny_city_base); replaced by original Manhattan perimeter skyline kit"),
    ("ny_empire_state",      "NewYork",  "empire-state-building-new-york-city-ny-usa.zip", "Original Blender 5.3 stepped Art-Deco supertall spire (inspired by classic Midtown setback silhouette, clean geometry without batmanCharMAIN) + CC0 limestone/metal PBR"),
    ("sh_holy_trinity",      "Shanghai", "holy-trinity-church-shanghai.zip",               "Original Blender 5.3 neo-Gothic red-brick heritage landmark inspired by historic Puxi architecture + CC0 brick/slate PBR"),
    ("sh_decimated",         "Shanghai", "shanghai-decimated.zip",                         "Original Blender 5.3 Shanghai commercial block kit (ShanghaiModularCatalog080 + art/world050_cities/exports/shanghai) + CC0 concrete/glass PBR"),
    ("sh_fire_signals",      "Shanghai", "vintage-shanghai-fire-station-traffic-signals.zip", "Original Blender 5.3 Shanghai municipal traffic signal & gantry props (HeroCorridor091 + CC0 painted steel PBR)"),
    ("sh_circuit_2018",      "Shanghai", "shanghai-international-circuit-2018-layout.zip", "ALREADY EXCLUDED (F1 circuit outside downtown Bund combat zone); no replacement needed for Bund map"),
    ("sh_crosswalk_signals", "Shanghai", "vintage-shanghai-crosswalk-signals.zip",         "Original Blender 5.3 Bund pedestrian crosswalk gantry & LED signal pole (HeroCorridor091 + CC0 weathered metal PBR)"),
    ("sh_apartments",        "Shanghai", "apartment-buildings-in-central-shanghai.zip",    "Original Blender 5.3 Puxi high-rise residential & heritage Bund colonnade kit (WorldShanghai + ShanghaiModularCatalog080) + CC0 PBR"),
    ("sh_sandboxie",         "Shanghai", "city-shanghai-sandboxie.zip",                    "Original Blender 5.3 Pudong/Lujiazui skyline backdrop kit (art/world_rebuild_v2/exports/shanghai + WorldShanghai towers) + CC0 glass/metal PBR"),
]

LICENSE_RE = re.compile(r"(licen[cs]e|readme|credit|author|copy|attrib|legal|notice|terms|cc-by|cc0)", re.I)
TEXT_EXTS = {".txt", ".md", ".rtf", ".html", ".htm", ".json", ".xml", ".pdf", ""}


def inspect_glb_asset_header(raw: bytes):
    try:
        if len(raw) < 28 or raw[:4] != b"glTF":
            return None
        jlen = struct.unpack_from("<I", raw, 12)[0]
        j = json.loads(raw[20 : 20 + jlen].decode("utf-8", errors="replace"))
        return j.get("asset", {})
    except Exception:
        return None


def scan_text_clues(raw: bytes):
    txt = raw[:8192].decode("utf-8", errors="ignore")
    clues = []
    for line in txt.splitlines()[:40]:
        ls = line.strip()
        if any(k in ls.lower() for k in ("copyright", "author", "license", "sketchfab", "creator", "blender", "turbosquid", "cgtrader", "google", "maps", "exported", "title", "source")):
            if len(ls) <= 180:
                clues.append(ls)
    return clues[:6]


def main():
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    records = []
    for slug, map_id, fname, replacement in ZIPS_15:
        zp = DL / fname
        if not zp.exists():
            records.append({"id": slug, "map": map_id, "zipName": fname, "exists": False, "releaseDecision": "HOLD_MISSING_ZIP", "replacement": replacement})
            continue
        sha16 = hashlib.sha256(zp.read_bytes()).hexdigest()[:16]
        license_files = []
        license_excerpts = []
        source_platform_clues = []
        glb_assets = []
        text_clues = []
        formats = set()
        suspicious_assets = []
        with zipfile.ZipFile(zp, "r") as zf:
            names = zf.namelist()
            for nm in names:
                low = nm.lower()
                ext = Path(nm).suffix.lower()
                if ext in (".glb", ".gltf", ".fbx", ".obj", ".mtl", ".dae", ".blend"):
                    formats.add(ext.lstrip(".").upper())
                if "sketchfab" in low or "turbosquid" in low or "cgtrader" in low:
                    source_platform_clues.append(nm)
                if "batman" in low or "marvel" in low or "transformer" in low:
                    suspicious_assets.append(nm)
                if LICENSE_RE.search(nm) and ext in TEXT_EXTS and not nm.endswith("/"):
                    license_files.append(nm)
                    try:
                        data = zf.read(nm)
                        license_excerpts.append({"file": nm, "excerpt": data[:600].decode("utf-8", errors="ignore").strip()})
                    except Exception:
                        pass
                elif ext in (".glb", ".gltf") and len(glb_assets) < 3:
                    try:
                        data = zf.read(nm)
                        if ext == ".glb":
                            hdr = inspect_glb_asset_header(data)
                            if hdr:
                                glb_assets.append({"file": nm, "asset": hdr})
                        else:
                            j = json.loads(data[:16384].decode("utf-8", errors="ignore"))
                            if "asset" in j:
                                glb_assets.append({"file": nm, "asset": j["asset"]})
                    except Exception:
                        pass
                elif ext in (".obj", ".mtl", ".txt", ".md") and len(text_clues) < 4:
                    try:
                        cl = scan_text_clues(zf.read(nm))
                        if cl:
                            text_clues.append({"file": nm, "clues": cl})
                    except Exception:
                        pass

        # Extract any explicit author/source/license string found in glTF asset extras or license files
        found_author = None
        found_license = None
        found_source = None
        for ga in glb_assets:
            a = ga.get("asset", {})
            ex = a.get("extras", {}) if isinstance(a.get("extras"), dict) else {}
            if ex.get("author") and not found_author:
                found_author = str(ex.get("author"))
            if a.get("copyright") and not found_author:
                found_author = str(a.get("copyright"))
            if ex.get("license") and not found_license:
                found_license = str(ex.get("license"))
            if ex.get("source") and not found_source:
                found_source = str(ex.get("source"))

        # Strict HOLD policy: if no verifiable commercial-safe license proof (e.g., CC0 / MIT / verified written purchase), keep HOLD!
        has_verifiable_proof = False
        if found_license and any(tok in found_license.upper() for tok in ("CC0", "PUBLIC DOMAIN")):
            has_verifiable_proof = True
        decision = "HOLD" if not has_verifiable_proof else "VERIFY_OWNER_SIGN_OFF"
        if suspicious_assets:
            decision = "HOLD_THIRD_PARTY_IP_DETECTED"

        records.append({
            "id": slug,
            "map": map_id,
            "zipName": fname,
            "exists": True,
            "bytes": zp.stat().st_size,
            "sha256Prefix": sha16,
            "fileCount": len(names),
            "formats": sorted(formats),
            "licenseFilesInZip": license_files,
            "licenseExcerpts": license_excerpts,
            "sourcePlatformClues": source_platform_clues,
            "glbAssetHeaders": glb_assets,
            "textClues": text_clues,
            "suspiciousEntries": suspicious_assets,
            "detectedSource": found_source or (f"SKETCHFAB_FILENAME_CLUE ({source_platform_clues[0]}) — no URL/receipt in ZIP" if source_platform_clues else "UNVERIFIED_LOCAL_DOWNLOAD (no source URL inside ZIP)"),
            "detectedAuthor": found_author or "UNKNOWN_NOT_DECLARED_IN_ZIP",
            "detectedLicense": found_license or "NONE_DECLARED_IN_ZIP",
            "releaseDecision": decision,
            "replacementPlan": replacement,
        })

    out = {
        "version": "0.9.2",
        "totalPackagesAudited": len(records),
        "holdCount": sum(1 for r in records if str(r.get("releaseDecision", "")).startswith("HOLD")),
        "clearedForPublicUpload": sum(1 for r in records if r.get("releaseDecision") == "CLEARED"),
        "packages": records,
    }
    OUT_JSON.write_text(json.dumps(out, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"LICENSE_AUDIT_15_DONE: total={out['totalPackagesAudited']} hold={out['holdCount']} cleared={out['clearedForPublicUpload']}")
    for r in records:
        print(f"  {r['id']:22s} | licFiles={len(r.get('licenseFilesInZip',[]))} | auth={str(r.get('detectedAuthor'))[:28]:28s} | lic={str(r.get('detectedLicense'))[:26]:26s} | {r['releaseDecision']}")


if __name__ == "__main__":
    main()
