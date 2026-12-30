// Talks to the MCP server that ships with Roblox Studio, over stdio. Prints only what a step needs.
//   node tools/studio_mcp050.mjs list [full]
//   node tools/studio_mcp050.mjs open <place.rbxlx>       in a window that stands at the start page
//   node tools/studio_mcp050.mjs <calls.json | -> [picture folder] <place.rbxlx>
//       calls: [{"tool": "...", "args": {...}, "wait": seconds, "max": characters}, ...]
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

// Every call goes to the Studio window that has this one file open, so other people's windows are never touched.
const [what, extra, place] = process.argv.slice(2);
const root = path.join(process.env.LOCALAPPDATA, "Roblox");
const child = spawn("cmd.exe", ["/c", path.join(root, "mcp.bat")], { stdio: ["pipe", "pipe", "pipe"], windowsHide: true });
const waiting = new Map();
let id = 0, rest = "", noise = "";
child.stderr.on("data", (d) => (noise += d));
child.stdout.on("data", (d) => {
    rest += d;
    let at;
    while ((at = rest.indexOf("\n")) >= 0) {
        const line = rest.slice(0, at).trim();
        rest = rest.slice(at + 1);
        if (!line) continue;
        let m;
        try { m = JSON.parse(line); } catch { continue; }
        if (m.id !== undefined && waiting.has(m.id)) { waiting.get(m.id)(m); waiting.delete(m.id); }
    }
});
const send = (m) => child.stdin.write(JSON.stringify({ jsonrpc: "2.0", ...m }) + "\n");
const ask = (method, params, seconds = 110) => new Promise((done, fail) => {
    const mine = ++id;
    waiting.set(mine, done);
    setTimeout(() => fail(new Error(`${method} gave no answer in ${seconds} s. ${noise.slice(-400)}`)), seconds * 1000).unref();
    send({ id: mine, method, params });
});
const sleep = (s) => new Promise((r) => setTimeout(r, s * 1000));

try {
    await ask("initialize", { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "titan-qa", version: "0.5.0" } }, 30);
    send({ method: "notifications/initialized" });
    if (what === "open") {
        const m = await ask("tools/call", { name: "list_roblox_studios", arguments: {} }, 30);
        const { studios } = JSON.parse(m.result.content[0].text);
        const free = studios.find((s) => !s.file && !s.place_id);
        if (!free) throw new Error("no window at the start page: " + JSON.stringify(studios));
        const r = await ask("tools/call", { name: "open_place", arguments: { file_path: extra, studio_id: free.id } }, 300);
        console.log(JSON.stringify(r.result ?? r.error).slice(0, 600));
    } else if (what === "list") {
        const { result } = await ask("tools/list", {}, 30);
        for (const t of result.tools) console.log(t.name, extra ? "\n  " + t.description.slice(0, 700) + "\n  " + JSON.stringify(t.inputSchema.properties) : Object.keys(t.inputSchema.properties ?? {}).join(","));
    } else {
        const calls = JSON.parse(fs.readFileSync(what === "-" ? 0 : what, "utf8"));
        let shot = 0, studio;
        for (let i = 0; i < 15 && !studio; i++) {
            const m = await ask("tools/call", { name: "list_roblox_studios", arguments: {} }, 30);
            const open = JSON.parse(m.result.content[0].text).studios.filter((s) => s.file === place || s.file === path.basename(place)) /* newer Studios tell the name alone */;
            if (open.length > 1) throw new Error(`${place} is open twice`);
            studio = open[0]?.id;
            if (!studio) await sleep(1);
        }
        if (!studio) throw new Error(`no Studio window has ${place} open: ` + (await ask("tools/call", { name: "list_roblox_studios", arguments: {} }, 30)).result.content[0].text);
        for (const c of calls) {
            if (c.tool) {
                const m = await ask("tools/call", { name: c.tool, arguments: { ...c.args, studio_id: studio } });
                for (const p of m.result?.content ?? [{ type: "text", text: JSON.stringify(m.error ?? m) }]) {
                    if (p.type === "image" && extra) {
                        const file = path.join(extra, `${c.name ?? "shot" + ++shot}.${p.mimeType.split("/")[1]}`);
                        fs.writeFileSync(file, Buffer.from(p.data, "base64"));
                        console.log(`[${c.tool}] picture ${file}`);
                    } else console.log(`[${c.tool}]`, (p.text ?? p.type).slice(0, c.max ?? 3000));
                }
            }
            if (c.wait) await sleep(c.wait);
        }
    }
} catch (e) {
    console.error(String(e));
    process.exitCode = 1;
}
child.stdin.end();
setTimeout(() => { child.kill(); process.exit(); }, 500);
