import hashlib
import json
import os
import re
import stat
import sys
import zipfile
from collections import defaultdict
from pathlib import Path

DOWNLOADS = Path(r"C:\Users\QUANG DUY\Downloads")
STAGING_ROOT = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\_HK080_STAGING")
REPORT_OUT = Path(r"C:\Users\QUANG DUY\Documents\TITAN_SYNC\TITAN_WORLD080\art\hongkong080\hk0_zip_audit.json")

TARGET_ZIPS = [
    ("hk01_hong_kong", "hong-kong.zip"),
    ("hk02_kowloon_city_plaza", "kowloon-city-plaza-11-nw-15b-15-hong-kong.zip"),
    ("hk03_hong_kong_2", "hong-kong (2).zip"),
    ("hk04_central_western_cmp", "hong-kong-central-and-western-cmp.zip"),
    ("hk05_transformers_hk", "transformers-forged-to-fight-hong-kong.zip"),
    ("hk06_monster_building", "hong-kong-monster-building.zip"),
    ("hk07_night_street_scene", "hong-kong-night-street-scene-free-game-ready.zip"),
    ("hk08_hong_kong_1", "hong-kong (1).zip"),
    ("hk09_evening", "evening.zip"),
]

MAX_ARCHIVE_UNCOMPRESSED = 2 * 1024 * 1024 * 1024  # 2 GiB safety limit per package
MAX_FILES_PER_ARCHIVE = 5000
DANGEROUS_EXTS = {".py", ".bat", ".cmd", ".ps1", ".exe", ".dll", ".vbs", ".js", ".mel", ".ms", ".sh", ".scr"}
TEXT_SCAN_EXTS = {".txt", ".md", ".lic", ".license", ".mtl", ".dae", ".json", ".xml", ".cfg"}
TEX_EXTS = {".png", ".jpg", ".jpeg", ".bmp", ".tga", ".tif", ".tiff", ".webp", ".dds", ".exr"}
MESH_EXTS = {".fbx", ".obj", ".dae", ".glb", ".gltf", ".blend", ".3ds", ".stl"}

LICENSE_RE = re.compile(
    r"(license|licence|copyright|creative\s+commons|cc-by|cc0|public\s+domain|sketchfab|author|creator|attribution|non-commercial|nc-sa|nd|editorial|kabam|hasbro|transformers)",
    re.IGNORECASE,
)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(1 << 20)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def is_symlink_zipinfo(info: zipfile.ZipInfo) -> bool:
    mode = info.external_attr >> 16
    return stat.S_ISLNK(mode)


def safe_extract_zip(zip_path: Path, dest_dir: Path, depth: int = 0) -> dict:
    dest_dir.mkdir(parents=True, exist_ok=True)
    result = {
        "zip_file": str(zip_path),
        "depth": depth,
        "crc_ok": False,
        "crc_bad_member": None,
        "traversal_blocked": [],
        "symlinks_blocked": [],
        "size_limit_exceeded": False,
        "file_limit_exceeded": False,
        "extracted_count": 0,
        "total_uncompressed_bytes": 0,
        "nested_zips": [],
        "scripts_flagged": [],
        "ext_counts": defaultdict(int),
    }

    with zipfile.ZipFile(zip_path, "r") as zf:
        bad = zf.testzip()
        result["crc_ok"] = bad is None
        result["crc_bad_member"] = bad

        infos = zf.infolist()
        if len(infos) > MAX_FILES_PER_ARCHIVE:
            result["file_limit_exceeded"] = True
            return result

        total_size = sum(i.file_size for i in infos)
        result["total_uncompressed_bytes"] = total_size
        if total_size > MAX_ARCHIVE_UNCOMPRESSED:
            result["size_limit_exceeded"] = True
            return result

        base_resolved = dest_dir.resolve()
        for info in infos:
            if info.is_dir():
                continue
            if is_symlink_zipinfo(info):
                result["symlinks_blocked"].append(info.filename)
                continue
            norm_rel = Path(*[p for p in Path(info.filename).parts if p not in ("", "/", "\\")])
            if ".." in norm_rel.parts:
                result["traversal_blocked"].append(info.filename)
                continue
            target = (base_resolved / norm_rel).resolve()
            try:
                if os.path.commonpath([str(base_resolved), str(target)]) != str(base_resolved):
                    result["traversal_blocked"].append(info.filename)
                    continue
            except ValueError:
                result["traversal_blocked"].append(info.filename)
                continue

            ext = target.suffix.lower()
            result["ext_counts"][ext or "(noext)"] += 1
            if ext in DANGEROUS_EXTS:
                result["scripts_flagged"].append(info.filename)
                # Do NOT execute; still record and skip writing executable
                continue

            target.parent.mkdir(parents=True, exist_ok=True)
            with zf.open(info, "r") as src, open(target, "wb") as dst:
                while True:
                    buf = src.read(1 << 20)
                    if not buf:
                        break
                    dst.write(buf)
            result["extracted_count"] += 1

            if ext == ".zip" and depth < 2:
                nested_dir = target.parent / (target.stem + "_nested")
                nested_res = safe_extract_zip(target, nested_dir, depth + 1)
                result["nested_zips"].append(nested_res)

    result["ext_counts"] = dict(result["ext_counts"])
    return result


def scan_extracted_package(slug: str, pkg_dir: Path) -> dict:
    meshes = []
    textures = []
    mtls = []
    license_files = []
    license_hints = []
    mtl_tex_refs = []
    mtl_missing_refs = []
    dae_info = []

    tex_hash_map = defaultdict(list)
    mesh_hash_map = defaultdict(list)

    all_files = sorted(p for p in pkg_dir.rglob("*") if p.is_file())
    for p in all_files:
        rel = str(p.relative_to(pkg_dir)).replace("\\", "/")
        ext = p.suffix.lower()
        sz = p.stat().st_size
        if re.search(r"(license|licence|readme|credit|author|copying|notice)", p.name, re.IGNORECASE):
            license_files.append(rel)

        if ext in MESH_EXTS:
            h = sha256_file(p)
            meshes.append({"rel": rel, "ext": ext, "bytes": sz, "sha256": h[:16]})
            mesh_hash_map[h].append(rel)
            if ext == ".dae":
                try:
                    raw = p.read_bytes()[:262144].decode("utf-8", errors="ignore")
                    author_m = re.findall(r"<author[^>]*>(.*?)</author>", raw, re.I | re.S)
                    tool_m = re.findall(r"<authoring_tool[^>]*>(.*?)</authoring_tool>", raw, re.I | re.S)
                    copy_m = re.findall(r"<copyright[^>]*>(.*?)</copyright>", raw, re.I | re.S)
                    img_m = re.findall(r"<init_from[^>]*>(.*?)</init_from>", raw, re.I | re.S)
                    dae_info.append({
                        "rel": rel,
                        "authors": [a.strip()[:120] for a in author_m if a.strip()],
                        "tools": [t.strip()[:120] for t in tool_m if t.strip()],
                        "copyright": [c.strip()[:160] for c in copy_m if c.strip()],
                        "init_from_count": len(img_m),
                        "init_from_sample": [x.strip() for x in img_m[:8]],
                    })
                except Exception as e:
                    dae_info.append({"rel": rel, "parse_error": str(e)})

        elif ext in TEX_EXTS:
            h = sha256_file(p)
            textures.append({"rel": rel, "ext": ext, "bytes": sz, "sha256": h[:16]})
            tex_hash_map[h].append(rel)

        elif ext == ".mtl":
            mtls.append(rel)
            try:
                txt = p.read_text(encoding="utf-8", errors="ignore")
                for line in txt.splitlines():
                    ls = line.strip()
                    if ls.lower().startswith(("map_", "bump", "disp", "refl")):
                        parts = ls.split()
                        if len(parts) >= 2:
                            ref = parts[-1]
                            mtl_tex_refs.append(ref)
                            cand1 = p.parent / ref
                            cand2 = p.parent / Path(ref).name
                            if not cand1.exists() and not cand2.exists():
                                # search anywhere in pkg_dir by basename
                                bn = Path(ref).name.lower()
                                found = any(f.name.lower() == bn for f in all_files)
                                if not found:
                                    mtl_missing_refs.append(ref)
            except Exception:
                pass

        if ext in TEXT_SCAN_EXTS and sz < 512 * 1024:
            try:
                txt = p.read_text(encoding="utf-8", errors="ignore")[:8192]
                for m in LICENSE_RE.finditer(txt):
                    s0 = max(0, m.start() - 40)
                    s1 = min(len(txt), m.end() + 80)
                    snippet = " ".join(txt[s0:s1].split())
                    if len(license_hints) < 12:
                        license_hints.append({"file": rel, "snippet": snippet[:160]})
            except Exception:
                pass

    dup_tex_groups = [v for v in tex_hash_map.values() if len(v) > 1]
    dup_mesh_groups = [v for v in mesh_hash_map.values() if len(v) > 1]
    dup_tex_extra = sum(len(g) - 1 for g in dup_tex_groups)
    dup_mesh_extra = sum(len(g) - 1 for g in dup_mesh_groups)

    return {
        "meshes": meshes,
        "mesh_count": len(meshes),
        "unique_mesh_hashes": len(mesh_hash_map),
        "duplicate_mesh_files": dup_mesh_extra,
        "textures_count": len(textures),
        "unique_texture_hashes": len(tex_hash_map),
        "duplicate_texture_files": dup_tex_extra,
        "duplicate_texture_groups_sample": dup_tex_groups[:8],
        "mtls": mtls,
        "mtl_tex_refs_count": len(mtl_tex_refs),
        "mtl_missing_refs": mtl_missing_refs[:20],
        "license_files": license_files,
        "license_hints": license_hints,
        "dae_info": dae_info,
        "tex_hashes": {k[:16]: v[0] for k, v in tex_hash_map.items()},
        "mesh_hashes": {k[:16]: v[0] for k, v in mesh_hash_map.items()},
    }


def main():
    STAGING_ROOT.mkdir(parents=True, exist_ok=True)
    REPORT_OUT.parent.mkdir(parents=True, exist_ok=True)

    packages = []
    cross_tex = defaultdict(list)
    cross_mesh = defaultdict(list)

    for slug, fname in TARGET_ZIPS:
        zpath = DOWNLOADS / fname
        if not zpath.exists():
            packages.append({"slug": slug, "zip_name": fname, "exists": False})
            continue

        zsha = sha256_file(zpath)
        pkg_dir = STAGING_ROOT / slug
        ext_res = safe_extract_zip(zpath, pkg_dir, depth=0)
        scan = scan_extracted_package(slug, pkg_dir)

        for th, rel in scan["tex_hashes"].items():
            cross_tex[th].append(f"{slug}:{rel}")
        for mh, rel in scan["mesh_hashes"].items():
            cross_mesh[mh].append(f"{slug}:{rel}")

        # Determine conservative legal classification
        if "transformers" in slug:
            license_status = "RESTRICTED_COMMERCIAL_IP_REFERENCE_ONLY"
            usage_policy = "LIGHTING_AND_COMPOSITION_REFERENCE_ONLY_NO_COMMIT_NO_DISTRIBUTE"
        elif scan["license_files"]:
            license_status = "NEEDS_MANUAL_LICENSE_FILE_REVIEW"
            usage_policy = "INTERNAL_QA_ONLY_UNTIL_VERIFIED"
        else:
            license_status = "UNKNOWN_NO_LICENSE_FILE_INTERNAL_EVAL_ONLY"
            usage_policy = "INTERNAL_QA_AND_REFERENCE_ONLY_NO_COMMIT_NO_DISTRIBUTE"

        pkg_entry = {
            "slug": slug,
            "zip_name": fname,
            "exists": True,
            "zip_bytes": zpath.stat().st_size,
            "zip_sha256": zsha,
            "staging_dir": str(pkg_dir),
            "extract": ext_res,
            "license_status": license_status,
            "usage_policy": usage_policy,
            "mesh_count": scan["mesh_count"],
            "unique_mesh_hashes": scan["unique_mesh_hashes"],
            "duplicate_mesh_files": scan["duplicate_mesh_files"],
            "meshes": scan["meshes"],
            "textures_count": scan["textures_count"],
            "unique_texture_hashes": scan["unique_texture_hashes"],
            "duplicate_texture_files": scan["duplicate_texture_files"],
            "duplicate_texture_groups_sample": scan["duplicate_texture_groups_sample"],
            "mtls": scan["mtls"],
            "mtl_tex_refs_count": scan["mtl_tex_refs_count"],
            "mtl_missing_refs": scan["mtl_missing_refs"],
            "license_files": scan["license_files"],
            "license_hints": scan["license_hints"],
            "dae_info": scan["dae_info"],
        }
        packages.append(pkg_entry)
        print(
            f"[HK0] {slug}: crc={ext_res['crc_ok']} files={ext_res['extracted_count']} "
            f"meshes={scan['mesh_count']}(dup={scan['duplicate_mesh_files']}) "
            f"tex={scan['textures_count']}(uniq={scan['unique_texture_hashes']},dup={scan['duplicate_texture_files']}) "
            f"mtlMissing={len(scan['mtl_missing_refs'])} licFiles={len(scan['license_files'])} "
            f"scripts={len(ext_res['scripts_flagged'])}"
        )

    cross_dup_tex = {k: v for k, v in cross_tex.items() if len(v) > 1}
    cross_dup_mesh = {k: v for k, v in cross_mesh.items() if len(v) > 1}

    report = {
        "staging_root": str(STAGING_ROOT),
        "total_packages": len(packages),
        "cross_package_duplicate_textures": len(cross_dup_tex),
        "cross_package_duplicate_meshes": len(cross_dup_mesh),
        "cross_package_duplicate_textures_sample": dict(list(cross_dup_tex.items())[:15]),
        "cross_package_duplicate_meshes_sample": dict(list(cross_dup_mesh.items())[:15]),
        "packages": packages,
    }
    REPORT_OUT.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"HK0_AUDIT_WRITTEN: {REPORT_OUT} crossDupTex={len(cross_dup_tex)} crossDupMesh={len(cross_dup_mesh)}")


if __name__ == "__main__":
    main()
