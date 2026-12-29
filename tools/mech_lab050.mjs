// Writes build/TitanSync_MechLab050.rbxlx: the lab's scripts plus the converted models as packed text. Local QA only.
//   node tools/mech_lab050.mjs [model ...]      all six when none is named
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";

const root = path.resolve(import.meta.dirname, "..");
const all = ["Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi"];
const models = process.argv.slice(2).length ? process.argv.slice(2) : all;
let n = 0;
const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const out = [];
const open = (kind, name, props = "") => out.push(`<Item class="${kind}" referent="L${n++}"><Properties><string name="Name">${name}</string>${props}</Properties>`);
const close = () => out.push("</Item>");
const leaf = (kind, name, props) => { open(kind, name, props); close(); };
const count = (v) => {
    const b = Buffer.alloc(4 + 4 + 5 + 1 + 8);
    b.writeUInt32LE(1, 0); b.writeUInt32LE(5, 4); b.write("Count", 8); b[13] = 6; b.writeDoubleLE(v, 14);
    return `<BinaryString name="AttributesSerialize">${b.toString("base64")}</BinaryString>`;
};
const module_ = (name) => leaf("ModuleScript", name, `<ProtectedString name="Source">${esc(fs.readFileSync(path.join(root, "src/client", name + ".luau"), "utf8"))}</ProtectedString>`);
const SMALL = /_(metal|rough|glow)\.rgba$/; // these maps lose nothing visible at half the side
function half(src) {
    const side = Math.sqrt(src.length / 4), h = side / 2, out = Buffer.alloc(h * h * 4);
    for (let y = 0; y < h; y++) for (let x = 0; x < h; x++) for (let c = 0; c < 4; c++) {
        const i = (y * 2 * side + x * 2) * 4 + c;
        out[(y * h + x) * 4 + c] = (src[i] + src[i + 4] + src[i + side * 4] + src[i + side * 4 + 4] + 2) >> 2;
    }
    return out;
}
function packed(name, file, cache) {
    const keep = file + (SMALL.test(file) ? ".half" : "") + ".zst";
    const src = SMALL.test(file) ? half(fs.readFileSync(file)) : fs.readFileSync(file);
    let z;
    if (cache && fs.existsSync(keep) && fs.statSync(keep).mtimeMs > fs.statSync(file).mtimeMs) z = fs.readFileSync(keep);
    else { z = zlib.zstdCompressSync(src, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 12 } }); fs.writeFileSync(keep, z); }
    const text = z.toString("base64"), step = 190000, parts = Math.ceil(text.length / step);
    open("Folder", name, count(parts));
    for (let i = 0; i < parts; i++) leaf("StringValue", String(i + 1), `<string name="Value">${text.slice(i * step, (i + 1) * step)}</string>`);
    close();
    return z.length;
}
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
let bytes = 0;
for (const m of models) {
    const dir = path.join(root, "assets_local/game", m);
    const spec = JSON.parse(fs.readFileSync(path.join(dir, "mech.json"), "utf8"));
    open("Folder", m);
    leaf("StringValue", "Spec", `<string name="Value">${esc(JSON.stringify(spec))}</string>`);
    let mine = 0;
    for (const f of fs.readdirSync(dir).filter((f) => /\.(rgba|bin)$/.test(f) && f !== "mesh.bin")) mine += packed(f.replace(/\.\w+$/, ""), path.join(dir, f), true);
    close();
    bytes += mine;
    console.log(m, (mine / 1e6).toFixed(1), "MB packed, spec", JSON.stringify(spec).length);
}
close(); close(); close();
open("StarterPlayer", "StarterPlayer");
open("StarterPlayerScripts", "StarterPlayerScripts");
leaf("LocalScript", "Lab", `<ProtectedString name="Source">${esc(fs.readFileSync(path.join(root, "lab/Lab.client.luau"), "utf8"))}</ProtectedString>`);
close(); close();
out.push("</roblox>");
const file = path.join(root, "build/TitanSync_MechLab050.rbxlx");
fs.writeFileSync(file, out.join("\n"));
console.log("LAB", (fs.statSync(file).size / 1e6).toFixed(1), "MB");
