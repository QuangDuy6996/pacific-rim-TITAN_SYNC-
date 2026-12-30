"""Takes the dark glass out of the near model of the pilot, so that the face of tools/face070.py can be seen through the clear one. The far models keep theirs.
blender -b --factory-startup --python-exit-code 1 -P tools/pilot_visor070.py          works on assets_local/game/Pilot (our own model); the closed one stays as lod0_closed.bin"""
import json, shutil, sys
import numpy as np
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from pilot_field060 import Field, GLASS
home = ROOT / "assets_local/game/Pilot"
spec = json.loads((home / "mech.json").read_text())
keep = home / "lod0_closed.bin"
if not keep.exists():
    shutil.copy(home / "lod0.bin", keep); (home / "mech_closed.json").write_text(json.dumps(spec))
spec = json.loads((home / "mech_closed.json").read_text())
raw, out, field = keep.read_bytes(), b"", Field(False)
for r in spec["lods"][0]:
    at = r["at"]
    def take(kind, n, w):
        global at
        a = np.frombuffer(raw, kind, n * w, at).reshape(n, w); at += a.nbytes; return a
    P, J, W, N = take("<f4", r["verts"], 3), take("u1", r["verts"], 4), take("u1", r["verts"], 4), take("i1", r["normals"], 3)
    at = (at + 3) // 4 * 4
    U = take("<f4", r["uvs"], 2); T, TN, TU = take("<u4", r["tris"], 3), take("<u4", r["tris"], 3), take("<u4", r["tris"], 3)
    mid = P[T].mean(1)
    glass = (field(mid.astype(np.float32))[1] == GLASS) & (mid[:, 1] > 1.62)
    def less(a, t):
        used = np.unique(t[~glass]); back = np.zeros(len(a), np.uint32); back[used] = np.arange(len(used)); return a[used], back[t[~glass]].astype("<u4"), used
    P2, T2, used = less(P, T); N2, TN2, _ = less(N, TN); U2, TU2, _ = less(U, TU)
    b = P2.tobytes() + J[used].tobytes() + W[used].tobytes() + N2.tobytes()
    b += b"\0" * (-len(b) % 4) + U2.tobytes() + T2.tobytes() + TN2.tobytes() + TU2.tobytes()
    print("VISOR", r["look"], int(glass.sum()), "of", len(T), "triangles were glass; its middle", mid[glass].mean(0).round(3), flush=True)
    r |= {"tris": len(T2), "verts": len(P2), "normals": len(N2), "uvs": len(U2), "at": len(out)}; out += b
spec["open"] = True
(home / "lod0.bin").write_bytes(out); (home / "mech.json").write_text(json.dumps(spec))
