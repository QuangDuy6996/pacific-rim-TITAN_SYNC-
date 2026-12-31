import hashlib
import json
import urllib.request
from pathlib import Path

OUT_DIR = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\external_cc0")
MANIFEST = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\HK_CC0_PBR_LICENSES.json")
UA = {"User-Agent": "TitanSync-HK080-CC0Fetcher/1.0"}

# Verified Poly Haven CC0 1.0 urban/harbor textures
POLYHAVEN_TEXTURES = [
    ("asphalt_02", "wet_asphalt"),
    ("corrugated_iron", "shop_shutter_metal"),
    ("grey_tiles", "hk_facade_tiles"),
    ("plastered_wall", "hk_tenement_plaster"),
    ("concrete_floor_02", "pier_concrete_wet"),
]


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode("utf-8"))


def download_file(url: str, dest: Path) -> dict:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if not dest.exists() or dest.stat().st_size == 0:
        req = urllib.request.Request(url, headers=UA)
        with urllib.request.urlopen(req, timeout=60) as r, open(dest, "wb") as f:
            while True:
                buf = r.read(1 << 18)
                if not buf:
                    break
                f.write(buf)
    h = hashlib.sha256()
    with open(dest, "rb") as f:
        while True:
            buf = f.read(1 << 18)
            if not buf:
                break
            h.update(buf)
    return {
        "path": str(dest.relative_to(Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080"))).replace("\\", "/"),
        "bytes": dest.stat().st_size,
        "sha256": h.hexdigest()[:16],
        "url": url,
    }


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    assets = []
    errors = []

    for asset_id, slot in POLYHAVEN_TEXTURES:
        try:
            info = fetch_json(f"https://api.polyhaven.com/info/{asset_id}")
            files_data = fetch_json(f"https://api.polyhaven.com/files/{asset_id}")
            saved = {}
            for map_key in ("Diffuse", "nor_gl", "Rough", "AO"):
                node = files_data.get(map_key, {})
                res1k = node.get("1k", {})
                fmt = res1k.get("jpg") or res1k.get("png")
                if not fmt:
                    continue
                url = fmt["url"]
                ext = ".jpg" if "jpg" in res1k else ".png"
                dest = OUT_DIR / slot / f"{asset_id}_{map_key}{ext}"
                saved[map_key] = download_file(url, dest)
            assets.append({
                "source": "Poly Haven",
                "asset_id": asset_id,
                "name": info.get("name", asset_id),
                "slot": slot,
                "page_url": f"https://polyhaven.com/a/{asset_id}",
                "authors": list((info.get("authors") or {}).keys()),
                "license": "CC0 1.0 Universal (Public Domain)",
                "attribution": f"{info.get('name', asset_id)} by {', '.join((info.get('authors') or {}).keys())} (CC0, polyhaven.com)",
                "files": saved,
            })
            print(f"[CC0] {asset_id} ({slot}): {len(saved)} maps OK")
        except Exception as e:
            errors.append({"asset_id": asset_id, "error": str(e)})
            print(f"[ERR] {asset_id}: {e}")

    MANIFEST.write_text(
        json.dumps(
            {"policy": "CC0_1_0_ONLY", "assets_downloaded": len(assets), "errors": errors, "assets": assets},
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )
    print(f"HK_CC0_PBR_DONE: {len(assets)} downloaded, {len(errors)} errors")


if __name__ == "__main__":
    main()
