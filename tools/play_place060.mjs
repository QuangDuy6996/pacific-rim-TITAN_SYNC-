// The whole game with the converted models inside, for Play on this computer only: build/TitanSync.rbxlx + ReplicatedStorage.MechData.
//   node tools/play_place060.mjs [out=NAME] [model ...]      all six when none is named; run tools/build.py (or rojo build) first. Writes build/NAME.rbxlx
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { all, models, writer } from "./mech_pack050.mjs";

const root = path.resolve(import.meta.dirname, "..");
const args = process.argv.slice(2), named = args.filter((a) => !a.startsWith("out="));
const names = named.length ? named : all;
const out = args.find((a) => a.startsWith("out="))?.slice(4) ?? "TitanSync_Play060";
const git = (...a) => execFileSync("git", a, { cwd: root, encoding: "utf8" }).trim();
const src = fs.readFileSync(path.join(root, "build/TitanSync.rbxlx"), "utf8");
const at = /<Item class="ReplicatedStorage"[^>]*>\s*<Properties>[\s\S]*?<\/Properties>/.exec(src);
if (!at) throw new Error("no ReplicatedStorage in the built place");
const w = writer("M");
w.open("Folder", "MechData");
models(w, [...names, ...(fs.existsSync(path.join(root, "assets_local/game/Pilot/mech.json")) && !names.includes("Pilot") ? ["Pilot"] : [])]); // the pilots: our own model, tools/pilot_*060.py
w.close();
w.leaf("StringValue", "BuildInfo", `<string name="Value">${git("rev-parse", "--short", "HEAD")}${git("status", "--porcelain", "src") ? "+edits" : ""}</string>`); // told in the output of Studio, so a picture can be matched to its source
const cut = at.index + at[0].length, file = path.join(root, `build/${out}.rbxlx`);
fs.writeFileSync(file, src.slice(0, cut) + "\n" + w.out.join("\n") + src.slice(cut));
console.log("PLAY", (fs.statSync(file).size / 1e6).toFixed(1), "MB");
