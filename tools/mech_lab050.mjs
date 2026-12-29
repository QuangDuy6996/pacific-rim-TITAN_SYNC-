// Writes build/TitanSync_MechLab050.rbxlx: the lab's scripts plus the converted models as packed text. Local QA only.
//   node tools/mech_lab050.mjs [model ...]      all six when none is named
import fs from "node:fs";
import path from "node:path";
import { all, esc, models as pack, writer } from "./mech_pack050.mjs";

const root = path.resolve(import.meta.dirname, "..");
const models = process.argv.slice(2).length ? process.argv.slice(2) : all;
const w = writer("L"), { out, open, close, leaf } = w;
const module_ = (name) => leaf("ModuleScript", name, `<ProtectedString name="Source">${esc(fs.readFileSync(path.join(root, "src/client", name + ".luau"), "utf8"))}</ProtectedString>`);
out.push('<roblox version="4">');
open("Workspace", "Workspace", '<bool name="StreamingEnabled">false</bool><float name="FallenPartsDestroyHeight">-500</float>');
close();
open("Lighting", "Lighting", '<float name="ClockTime">9.6</float><float name="Brightness">2.6</float><bool name="GlobalShadows">true</bool><token name="Technology">4</token><float name="EnvironmentDiffuseScale">0.7</float><float name="EnvironmentSpecularScale">0.9</float><Color3 name="OutdoorAmbient"><R>0.42</R><G>0.46</G><B>0.52</B></Color3><float name="ExposureCompensation">0.1</float>');
leaf("Atmosphere", "Atmosphere", '<float name="Density">0.24</float><float name="Haze">1.2</float>');
close();
open("Players", "Players", '<bool name="CharacterAutoLoads">false</bool>');
close();
open("ReplicatedStorage", "ReplicatedStorage");
open("Folder", "MechLab");
for (const m of ["HeavyLocomotion", "CreatureLocomotion", "KaijuMoves", "MechMaintenance", "Deployment", "MechStyles", "MechMoves", "MechBody", "MechFx", "MechWeapons", "MechImpact", "MechReact", "MechDamage", "MechCombo", "MechCamera", "MechSound", "MechGear"]) module_(m);
open("Folder", "Data");
pack(w, models);
close(); close(); close();
open("StarterPlayer", "StarterPlayer");
open("StarterPlayerScripts", "StarterPlayerScripts");
leaf("LocalScript", "Lab", `<ProtectedString name="Source">${esc(fs.readFileSync(path.join(root, "lab/Lab.client.luau"), "utf8"))}</ProtectedString>`);
close(); close();
out.push("</roblox>");
const file = path.join(root, "build/TitanSync_MechLab050.rbxlx");
fs.writeFileSync(file, out.join("\n"));
console.log("LAB", (fs.statSync(file).size / 1e6).toFixed(1), "MB");
