// Packs converted models as text for a local place file. Used by mech_lab050.mjs and play_place050.mjs; nothing is uploaded.
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";

const root = path.resolve(import.meta.dirname, "..");
export const all = ["Gipsy", "Striker", "Atlas", "Hunter", "Leatherback", "Otachi"];
export const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
export function writer(tag) {
    const out = [];
    let n = 0;
    const open = (kind, name, props = "") => out.push(`<Item class="${kind}" referent="${tag}${n++}"><Properties><string name="Name">${name}</string>${props}</Properties>`);
    const close = () => out.push("</Item>");
    const leaf = (kind, name, props) => { open(kind, name, props); close(); };
    return { out, open, close, leaf };
}
const count = (v) => {
    const b = Buffer.alloc(4 + 4 + 5 + 1 + 8);
    b.writeUInt32LE(1, 0); b.writeUInt32LE(5, 4); b.write("Count", 8); b[13] = 6; b.writeDoubleLE(v, 14);
    return `<BinaryString name="AttributesSerialize">${b.toString("base64")}</BinaryString>`;
};
const SMALL = /_(metal|rough|glow)\.rgba$/; // these maps lose nothing visible at half the side
// A smaller picture of slopes has flatter rivets and seams: averaging takes their height away, this gives it back.
function steeper(src, by) {
    for (let i = 0; i < src.length; i += 4) for (let c = 0; c < 2; c++) src[i + c] = Math.max(0, Math.min(255, Math.round(127.5 + (src[i + c] - 127.5) * by)));
    return src;
}
// Where the slopes are kept at half the side, the paint carries the rivets and seams: light on what stands out, dark in the groove around it.
function etched(color, normal, by) {
    const side = Math.sqrt(color.length / 4), out = Buffer.from(color);
    if (normal.length !== color.length) return out;
    const at = (x, y, c) => normal[(Math.min(side - 1, Math.max(0, y)) * side + Math.min(side - 1, Math.max(0, x))) * 4 + c];
    for (let y = 0; y < side; y++) for (let x = 0; x < side; x++) {
        const bend = (at(x + 1, y, 0) - at(x - 1, y, 0) + at(x, y - 1, 1) - at(x, y + 1, 1)) / 255;
        if (Math.abs(bend) < 0.03) continue; // the grain of the picture, not a rivet
        const k = Math.max(0.55, Math.min(1.4, 1 + by * bend)), i = (y * side + x) * 4;
        for (let c = 0; c < 3; c++) out[i + c] = Math.min(255, Math.round(out[i + c] * k));
    }
    return out;
}
function half(src) {
    const side = Math.sqrt(src.length / 4), h = side / 2, out = Buffer.alloc(h * h * 4);
    for (let y = 0; y < h; y++) for (let x = 0; x < h; x++) for (let c = 0; c < 4; c++) {
        const i = (y * 2 * side + x * 2) * 4 + c;
        out[(y * h + x) * 4 + c] = (src[i] + src[i + 4] + src[i + side * 4] + src[i + side * 4 + 4] + 2) >> 2;
    }
    return out;
}
// halves: how often the side is halved. The engine's budget holds one large set beside the foe, so a model with many sheets gets smaller side maps.
function halvesFor(file, sheets) {
    if (!file.endsWith(".rgba")) return 0;
    if (sheets === 2 && // two sheets and 68 000 triangles: so the pilots and a foe with 28 000 fit beside it
         /_(metal|rough|glow)\.rgba$/.test(file)) return 2;
    if (SMALL.test(file)) return sheets >= 4 ? 2 : 1;
    return /_normal\.rgba$/.test(file) && sheets >= 2 ? 1 : 0;
}
function packed({ open, close, leaf }, name, file, cache, halves, slopes) {
    const keep = file + (slopes ? ".e" : "") + (halves ? `.h${halves}${/_normal/.test(file) ? "s" : ""}` : "") + ".zst";
    let src = fs.readFileSync(file);
    if (slopes) src = etched(src, fs.readFileSync(slopes), 1.5);
    for (let i = 0; i < halves; i++) src = half(src);
    if (halves && /_normal\.rgba$/.test(file)) src = steeper(src, 1.7);
    let z;
    if (cache && fs.existsSync(keep) && fs.statSync(keep).mtimeMs > fs.statSync(file).mtimeMs) z = fs.readFileSync(keep);
    else { z = zlib.zstdCompressSync(src, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 12 } }); fs.writeFileSync(keep, z); }
    const text = z.toString("base64"), step = 190000, parts = Math.ceil(text.length / step);
    open("Folder", name, count(parts));
    for (let i = 0; i < parts; i++) leaf("StringValue", String(i + 1), `<string name="Value">${text.slice(i * step, (i + 1) * step)}</string>`);
    close();
    return z.length;
}
// One folder for each model, into the item that is open.
export function models(w, names) {
    let bytes = 0;
    for (const m of names) {
        const dir = path.join(root, "assets_local/game", m);
        const spec = JSON.parse(fs.readFileSync(path.join(dir, "mech.json"), "utf8"));
        w.open("Folder", m);
        w.leaf("StringValue", "Spec", `<string name="Value">${esc(JSON.stringify(spec))}</string>`);
        let mine = 0;
        const files = fs.readdirSync(dir).filter((f) => /\.(rgba|bin)$/.test(f) && f !== "mesh.bin"), sheets = files.filter((f) => /_color\.rgba$/.test(f)).length;
        for (const f of files) {
            const n = halvesFor(f, sheets), name = f.replace(/\.\w+$/, "");
            const slopes = /_color\.rgba$/.test(f) && sheets >= 2 ? path.join(dir, f.replace("_color", "_normal")) : null;
            mine += packed(w, name, path.join(dir, f), true, n, slopes);
            if (f.endsWith(".rgba")) mine += packed(w, name + "_s", path.join(dir, f), true, SMALL.test(f) || n ? 2 : 1); // for the machines of the others
        }
        w.close();
        bytes += mine;
        console.log(m, (mine / 1e6).toFixed(1), "MB packed, spec", JSON.stringify(spec).length);
    }
    return bytes;
}
