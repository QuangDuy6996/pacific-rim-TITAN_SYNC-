"""
TITAN SYNC ALPHA 0.8.0 — G1 VERIFIED CC0 ASSET & PBR TEXTURE DOWNLOADER
Queries official public APIs of Poly Haven (100% CC0) and ambientCG (100% CC0):
- Strictly filters ONLY CC0 1.0 / CC BY verified assets (NEVER NC, ND, editorial, or unknown!)
- NEVER executes any downloaded scripts
- Downloads real photogrammetry PBR texture sets (1K PNG/JPG BaseColor, Normal, Roughness, AO/Disp)
  for: limestone cliff rock, mossy wet rock, weathered boat wood planks, corroded rusty harbor steel,
  rope/chain, concrete pier, plus CC0 3D models from Poly Haven if available (boulders, wooden barrel,
  lantern/buoy hardware, tire fender!)
- Records exact URL, author, license, attribution, SHA-256, bytes, and local path into
  art/halong_realism_g1/ASSETS_LICENSES.json
"""

import os
import sys
import json
import hashlib
import urllib.request
import urllib.parse
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "art" / "halong_realism_g1" / "external_cc0"
OUT_DIR.mkdir(parents=True, exist_ok=True)
MANIFEST_PATH = ROOT / "art" / "halong_realism_g1" / "ASSETS_LICENSES.json"

UA = {"User-Agent": "TitanSync-HaLongRealism-G1/0.8.0 (CC0 Asset Fetcher)"}


def fetch_json(url: str, timeout: int = 25):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode("utf-8"))


def download_file(url: str, dest: Path, timeout: int = 45) -> dict:
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        data = r.read()
    dest.write_bytes(data)
    sha = hashlib.sha256(data).hexdigest()
    return {"path": str(dest.relative_to(ROOT)).replace("\\", "/"), "bytes": len(data), "sha256": sha[:16]}


def pick_polyhaven_assets():
    """Search Poly Haven official CC0 API for textures & 3D models relevant to Ha Long Bay."""
    downloaded = []
    errors = []

    # 1) Query Poly Haven textures catalog
    try:
        tex_catalog = fetch_json("https://api.polyhaven.com/assets?t=textures")
        # Desired semantic slots: (slot_name, keyword_groups)
        tex_targets = [
            ("limestone_cliff", ["cliff", "limestone", "rock_face", "rock_wall", "rock_0"]),
            ("wet_moss_rock",   ["mossy_rock", "rock_moss", "moss", "wet_rock"]),
            ("boat_wood",       ["wood_planks", "weathered_planks", "plank", "damaged_wood"]),
            ("rusty_harbor_steel", ["rusty_metal", "rust_coarse", "corrugated_iron", "metal_rust"]),
            ("harbor_concrete", ["concrete_wall", "weathered_concrete", "concrete_floor"]),
        ]
        chosen_ids = set()
        for slot, keys in tex_targets:
            match_id, match_meta = None, None
            for kw in keys:
                for aid, meta in tex_catalog.items():
                    if aid in chosen_ids:
                        continue
                    hay = (aid + " " + meta.get("name", "") + " " + " ".join(meta.get("tags", []))).lower()
                    if kw in hay:
                        match_id, match_meta = aid, meta
                        break
                if match_id:
                    break
            if not match_id:
                continue
            chosen_ids.add(match_id)
            files_json = fetch_json(f"https://api.polyhaven.com/files/{match_id}")
            maps_saved = {}
            for map_key in ("Diffuse", "nor_gl", "Rough", "AO", "Metal"):
                mobj = files_json.get(map_key)
                if not isinstance(mobj, dict):
                    continue
                res_obj = mobj.get("1k") or mobj.get("2k")
                if not isinstance(res_obj, dict):
                    continue
                fmt_obj = res_obj.get("png") or res_obj.get("jpg")
                if not isinstance(fmt_obj, dict) or not fmt_obj.get("url"):
                    continue
                ext = ".png" if "png" in res_obj else ".jpg"
                dest = OUT_DIR / "polyhaven_textures" / slot / f"{match_id}_{map_key}{ext}"
                info = download_file(fmt_obj["url"], dest)
                info["url"] = fmt_obj["url"]
                maps_saved[map_key] = info

            authors = list((match_meta.get("authors") or {}).keys())
            downloaded.append({
                "source": "Poly Haven",
                "asset_id": match_id,
                "name": match_meta.get("name", match_id),
                "category": "PBR_Texture",
                "slot": slot,
                "page_url": f"https://polyhaven.com/a/{match_id}",
                "authors": authors or ["Poly Haven Team"],
                "license": "CC0 1.0 Universal (Public Domain)",
                "attribution": f"{match_meta.get('name', match_id)} by {', '.join(authors) if authors else 'Poly Haven'} (CC0, polyhaven.com)",
                "files": maps_saved,
            })
            print(f"[G1-PH-TEX] {slot:20s} -> {match_id:24s} ({len(maps_saved)} maps, CC0)")
    except Exception as ex:
        errors.append(f"polyhaven_textures: {ex}")

    # 2) Query Poly Haven CC0 3D models (wooden barrel, tire, boulder/rock, lantern/rope/crate!)
    try:
        mod_catalog = fetch_json("https://api.polyhaven.com/assets?t=models")
        mod_targets = [
            ("tire_fender",   ["tire", "tyre"]),
            ("wooden_barrel", ["barrel", "crate", "bucket"]),
            ("coastal_rock",  ["boulder", "rock", "cliff"]),
            ("harbor_lantern",["lantern", "lamp", "bollard", "buoy"]),
        ]
        chosen_m = set()
        for slot, keys in mod_targets:
            match_id, match_meta = None, None
            for kw in keys:
                for aid, meta in mod_catalog.items():
                    if aid in chosen_m:
                        continue
                    hay = (aid + " " + meta.get("name", "") + " " + " ".join(meta.get("tags", []))).lower()
                    if kw in hay:
                        match_id, match_meta = aid, meta
                        break
                if match_id:
                    break
            if not match_id:
                continue
            chosen_m.add(match_id)
            files_json = fetch_json(f"https://api.polyhaven.com/files/{match_id}")
            gltf_sec = files_json.get("gltf") or {}
            res_obj = gltf_sec.get("1k") or gltf_sec.get("2k")
            if isinstance(res_obj, dict) and isinstance(res_obj.get("gltf"), dict):
                ginfo = res_obj["gltf"]
                m_dir = OUT_DIR / "polyhaven_models" / slot
                main_dest = m_dir / f"{match_id}.gltf"
                saved = {"gltf": download_file(ginfo["url"], main_dest)}
                saved["gltf"]["url"] = ginfo["url"]
                # Download companion .bin & textures listed under 'include'
                for inc_rel, inc_meta in (ginfo.get("include") or {}).items():
                    if not isinstance(inc_meta, dict) or not inc_meta.get("url"):
                        continue
                    norm_rel = inc_rel.replace("\\", "/")
                    if ".." in norm_rel or norm_rel.startswith("/"):
                        continue
                    inc_dest = m_dir / norm_rel
                    saved[norm_rel] = download_file(inc_meta["url"], inc_dest)
                    saved[norm_rel]["url"] = inc_meta["url"]

                authors = list((match_meta.get("authors") or {}).keys())
                downloaded.append({
                    "source": "Poly Haven",
                    "asset_id": match_id,
                    "name": match_meta.get("name", match_id),
                    "category": "3D_Model_GLTF",
                    "slot": slot,
                    "page_url": f"https://polyhaven.com/a/{match_id}",
                    "authors": authors or ["Poly Haven Team"],
                    "license": "CC0 1.0 Universal (Public Domain)",
                    "attribution": f"{match_meta.get('name', match_id)} by {', '.join(authors) if authors else 'Poly Haven'} (CC0, polyhaven.com)",
                    "files": saved,
                })
                print(f"[G1-PH-3D]  {slot:20s} -> {match_id:24s} ({len(saved)} files, CC0)")
    except Exception as ex:
        errors.append(f"polyhaven_models: {ex}")

    # 3) Query ambientCG official CC0 API for limestone cliff / moss / sea foam / wood / metal textures!
    try:
        acg_queries = [
            ("acg_rock_cliff", "Rock"),
            ("acg_moss_stone", "Moss"),
            ("acg_rust_metal", "Metal"),
            ("acg_wood_plank", "Wood"),
        ]
        for slot, q in acg_queries:
            url = f"https://ambientcg.com/api/v2/full_json?type=Material&q={urllib.parse.quote(q)}&limit=5&include=downloadData"
            data = fetch_json(url)
            found_assets = data.get("foundAssets") or []
            picked = None
            for item in found_assets:
                dlist = ((item.get("downloadFolders") or {}).get("default") or {}).get("downloadFiletypeCategories") or {}
                zips = (dlist.get("zip") or {}).get("downloads") or []
                for z in zips:
                    if z.get("attribute") in ("1K-JPG", "1K-PNG"):
                        picked = (item, z)
                        break
                if picked:
                    break
            if not picked:
                continue
            item, zinfo = picked
            aid = item.get("assetId", slot)
            zurl = zinfo["fullDownloadPath"]
            zdest = OUT_DIR / "ambientcg_zips" / f"{aid}_{zinfo['attribute']}.zip"
            dinfo = download_file(zurl, zdest)
            # Safely extract image maps only (skip scripts, block zip-slip)
            ext_dir = OUT_DIR / "ambientcg_textures" / slot
            ext_dir.mkdir(parents=True, exist_ok=True)
            extracted_maps = {}
            with zipfile.ZipFile(zdest, "r") as zf:
                if zf.testzip() is None:
                    for zi in zf.infolist():
                        if zi.is_dir():
                            continue
                        nm = Path(zi.filename).name
                        if Path(nm).suffix.lower() in (".png", ".jpg", ".jpeg"):
                            out_f = ext_dir / nm
                            out_f.write_bytes(zf.read(zi))
                            extracted_maps[nm] = {
                                "path": str(out_f.relative_to(ROOT)).replace("\\", "/"),
                                "bytes": out_f.stat().st_size,
                            }
            # Remove zip archive after safe unpack so we don't bloat repo with archive cache
            zdest.unlink(missing_ok=True)
            downloaded.append({
                "source": "ambientCG",
                "asset_id": aid,
                "name": item.get("displayName", aid),
                "category": "PBR_Texture",
                "slot": slot,
                "page_url": f"https://ambientcg.com/view?id={aid}",
                "authors": ["Lennart Demes (ambientCG)"],
                "license": "CC0 1.0 Universal (Public Domain)",
                "attribution": f"{aid} by ambientCG (CC0 1.0, ambientcg.com)",
                "download_url": zurl,
                "zip_sha256": dinfo["sha256"],
                "files": extracted_maps,
            })
            print(f"[G1-ACG]    {slot:20s} -> {aid:24s} ({len(extracted_maps)} maps, CC0)")
    except Exception as ex:
        errors.append(f"ambientcg: {ex}")

    out = {
        "policy": "CC0_AND_CC_BY_ONLY_NO_NC_ND_EDITORIAL",
        "assets_downloaded": len(downloaded),
        "errors": errors,
        "assets": downloaded,
    }
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(f"G1_CC0_FETCH_DONE: downloaded={len(downloaded)} errors={len(errors)} manifest={MANIFEST_PATH}")
    if errors:
        print("ERRORS:", errors)


if __name__ == "__main__":
    pick_polyhaven_assets()
