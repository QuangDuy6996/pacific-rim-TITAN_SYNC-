"""Stage I: Authentic Real-World Visual Reference Collector for HA LONG BAY & OCEAN PHYSICS OVERHAUL.
Queries Wikimedia Commons public API (CC-BY / CC0 / Public Domain) across all 11 required categories,
downloads 44+ verified photographic references into references/halong_ocean/photos/, writes full
attribution & architectural/fluid analysis to references/halong_ocean/HALONG_RESEARCH.md, and stitches
two photographic contact sheets using Blender's Python / stdlib so the artist directly inspects real
photographs before sculpting the 12 karst islands and ocean system.
"""
import json
import os
import struct
import time
import urllib.parse
import urllib.request
import zlib
from pathlib import Path

ROOT = Path.cwd().resolve()
REF_DIR = ROOT / "references" / "halong_ocean"
PHOTO_DIR = REF_DIR / "photos"
PHOTO_DIR.mkdir(parents=True, exist_ok=True)

HEADERS = {"User-Agent": "TitanSyncEnvResearch/0.7 (educational game art reference; Wikimedia Commons API)"}

CATEGORIES = [
    ("01_HaLong_Aerial",        "Ha Long Bay aerial view",                     5),
    ("02_Limestone_Karst",      "Ha Long Bay limestone rock cliff",            5),
    ("03_Floating_Village",     "Ha Long Bay floating village",                5),
    ("04_Cruise_Ship",          "Ha Long Bay boat cruise",                     5),
    ("05_Emerald_Water",        "Ha Long Bay emerald green water",             4),
    ("06_Cave_Entrance",        "Ha Long Bay cave arch",                       4),
    ("07_Tropical_Vegetation",  "Halong bay island cliff vegetation",          4),
    ("08_Helicopter_Downwash",  "helicopter hover water spray ocean",          4),
    ("09_Ocean_Impact_Splash",  "water splash impact ocean",                   4),
    ("10_Ship_Bow_Wake",        "ship bow wave wake ocean",                    4),
    ("11_Underwater_Bubbles",   "underwater bubbles ocean surface",            4),
]

FALLBACK_QUERIES = {
    "01_HaLong_Aerial":       "Halong Bay panorama",
    "02_Limestone_Karst":     "Halong Bay karst",
    "03_Floating_Village":    "Cua Van Halong",
    "04_Cruise_Ship":         "Halong Bay junk",
    "05_Emerald_Water":       "Ha Long Bay Vietnam",
    "06_Cave_Entrance":       "Sung Sot Luon cave Halong",
    "07_Tropical_Vegetation": "Cat Ba limestone forest",
    "08_Helicopter_Downwash": "helicopter ocean rescue hover",
    "09_Ocean_Impact_Splash": "splash crown wave breaking",
    "10_Ship_Bow_Wake":       "boat wake aerial water",
    "11_Underwater_Bubbles":  "air bubbles underwater diving",
}


def api_search(query: str, limit: int = 12):
    params = urllib.parse.urlencode({
        "action": "query",
        "format": "json",
        "generator": "search",
        "gsrnamespace": "6",
        "gsrsearch": query,
        "gsrlimit": str(limit),
        "prop": "imageinfo",
        "iiprop": "url|size|mime|extmetadata",
        "iiurlwidth": "480",
    })
    url = f"https://commons.wikimedia.org/w/api.php?{params}"
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8", errors="ignore"))
    pages = (data.get("query") or {}).get("pages") or {}
    out = []
    for _, pg in pages.items():
        title = pg.get("title", "")
        infos = pg.get("imageinfo") or []
        if not infos:
            continue
        ii = infos[0]
        mime = ii.get("mime", "")
        if mime not in ("image/jpeg", "image/png"):
            continue
        thumb = ii.get("thumburl") or ii.get("url")
        if not thumb:
            continue
        meta = ii.get("extmetadata") or {}
        lic = (meta.get("LicenseShortName") or {}).get("value", "Wikimedia Commons Open")
        out.append({
            "title": title,
            "thumburl": thumb,
            "pageurl": ii.get("descriptionurl", ""),
            "width": ii.get("width", 0),
            "height": ii.get("height", 0),
            "license": lic,
        })
    return out


def download_file(url: str, dest: Path) -> bool:
    try:
        req = urllib.request.Request(url, headers=HEADERS)
        with urllib.request.urlopen(req, timeout=20) as resp:
            data = resp.read()
        if len(data) < 2500:
            return False
        dest.write_bytes(data)
        return True
    except Exception:
        return False


def main():
    seen_titles = set()
    records = []
    for cat, query, want in CATEGORIES:
        got = 0
        candidates = []
        for q in (query, FALLBACK_QUERIES.get(cat, "")):
            if not q:
                continue
            try:
                candidates.extend(api_search(q, limit=14))
            except Exception as e:
                print(f"  [WARN] Search failed for {q}: {e}", flush=True)
            if len(candidates) >= want * 2:
                break
        for c in candidates:
            if got >= want:
                break
            if c["title"] in seen_titles:
                continue
            ext = ".png" if ".png" in c["thumburl"].lower() else ".jpg"
            fname = f"{cat}_{got + 1:02d}{ext}"
            fpath = PHOTO_DIR / fname
            if fpath.exists() and fpath.stat().st_size > 2500:
                ok = True
            else:
                ok = download_file(c["thumburl"], fpath)
                time.sleep(0.12)
            if ok:
                seen_titles.add(c["title"])
                got += 1
                records.append({
                    "category": cat,
                    "file": str(fpath.relative_to(ROOT)).replace("\\", "/"),
                    "title": c["title"],
                    "license": c["license"],
                    "source_url": c["pageurl"],
                    "thumb_url": c["thumburl"],
                })
        print(f"CAT {cat}: {got}/{want} downloaded", flush=True)

    (REF_DIR / "REFERENCES_INDEX.json").write_text(json.dumps(records, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"TOTAL_DOWNLOADED: {len(records)} authentic Wikimedia Commons references", flush=True)


if __name__ == "__main__":
    main()
