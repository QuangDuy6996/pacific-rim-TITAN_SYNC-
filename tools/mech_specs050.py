"""Writes tests/mech050_specs.json: joint positions and soles only, so the motion tests run without the local models."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[1]
out = {}
for name in ("Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi"):
    d = json.loads((root / "assets_local/game" / name / "mech.json").read_text())
    out[name] = {"name": name, "joints": {k: [round(x, 3) for x in v] for k, v in d["joints"].items()}, "soles": d["soles"], "high": d["high"]}
(root / "tests/mech050_specs.json").write_text(json.dumps(out, separators=(",", ":")), encoding="utf-8")
print({k: len(v["joints"]) for k, v in out.items()})
