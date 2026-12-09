// Kontrola rozhraní webového editoru obsahu 04 (obsah/04-konverzace/Editor obsahu.html) v Edge nebo Chrome
// bez okna. Stránku servíruje místní server (http://127.0.0.1), složku zkopíruje do úložiště prohlížeče
// (OPFS, skutečný FileSystemDirectoryHandle jako po výběru složky), takže repozitář zůstane beze změny.
//
//   node tools/editor_obsahu_check.mjs [--browser <msedge.exe|chrome.exe>]
//
// Projde: zapamatovanou složku po znovunačtení, kontrolu za chodu u pole, Zpět a Znovu, uložení se zálohou
// v _zalohy (mění jen upravený řádek), přidání, posun a kopii tahu, přejmenování údaje karty, průvodce novým
// rozhovorem, režim jen pro čtení (Firefox) a ZIP se změnami. Výběr složky oknem Windows a ukládání ze stránky
// otevřené přes file:// automaticky ověřit nejde (DevTools okno výběru jen zruší); to je ruční krok v návodu.
import { spawn } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const CONTENT = path.join(ROOT, "obsah", "04-konverzace");
const BROWSERS = [
  process.env.EDITOR_BROWSER,
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
].filter(Boolean);
const args = process.argv.slice(2);
const browser = args.includes("--browser") ? args[args.indexOf("--browser") + 1] : BROWSERS.find((item) => fs.existsSync(item));
if (!browser) { console.error("EDITOR CHYBA: chybí Edge nebo Chrome (--browser <cesta>)"); process.exit(2); }
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// Textové soubory složky (bez _adb a _zalohy), jak je vidí výběr složky.
function contentFiles(dir, prefix = "") {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.isDirectory()) { if (!entry.name.startsWith("_") && !entry.name.startsWith(".")) out.push(...contentFiles(path.join(dir, entry.name), `${prefix}${entry.name}/`)); }
    else if (entry.name.toLowerCase().endsWith(".txt")) out.push(`${prefix}${entry.name}`);
  }
  return out;
}

const server = http.createServer((request, response) => {
  const rel = decodeURIComponent(new URL(request.url, "http://x").pathname).replace(/^\/+/, "");
  const file = path.resolve(CONTENT, rel || "Editor obsahu.html");
  if (!file.startsWith(CONTENT) || !fs.existsSync(file) || !fs.statSync(file).isFile()) { response.writeHead(404); response.end(); return; }
  response.writeHead(200, { "Content-Type": file.endsWith(".html") ? "text/html; charset=utf-8" : "text/plain; charset=utf-8", "Cache-Control": "no-store" });
  response.end(fs.readFileSync(file));
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const page = `http://127.0.0.1:${server.address().port}/Editor%20obsahu.html`;
const profile = fs.mkdtempSync(path.join(os.tmpdir(), "editor-obsahu-"));
const port = 9300 + Math.floor(Math.random() * 500);
const proc = spawn(browser, ["--headless=new", `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, "--no-first-run", "--disable-extensions", "--window-size=1366,768", page], { stdio: "ignore" });
const started = Date.now();
let ws;
const checks = [], failures = [], problems = [];

function done(code) {
  try { ws && ws.close(); } catch { /* zavřeno */ }
  proc.kill();
  server.close();
  setTimeout(() => { try { fs.rmSync(profile, { recursive: true, force: true }); } catch { /* prohlížeč ještě drží soubory */ } process.exit(code); }, 600);
}

try {
  let target;
  for (let i = 0; i < 75 && !target; i++) {
    await sleep(200);
    try { target = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find((item) => item.type === "page"); } catch { /* ještě neběží */ }
  }
  if (!target) throw new Error(`${path.basename(browser)} bez okna nenaběhl`);
  ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => { ws.addEventListener("open", resolve); ws.addEventListener("error", reject); });
  let id = 0;
  const pending = new Map();
  ws.addEventListener("message", (event) => {
    const msg = JSON.parse(event.data);
    if (msg.id && pending.has(msg.id)) { pending.get(msg.id)(msg); pending.delete(msg.id); }
    if (msg.method === "Runtime.exceptionThrown") problems.push(msg.params.exceptionDetails.exception?.description || msg.params.exceptionDetails.text);
    if (msg.method === "Runtime.consoleAPICalled" && ["error", "warning"].includes(msg.params.type)) problems.push(msg.params.args.map((a) => a.value ?? a.description).join(" "));
  });
  const send = (method, params = {}) => new Promise((resolve) => { const n = ++id; pending.set(n, resolve); ws.send(JSON.stringify({ id: n, method, params })); });
  const run = async (body) => {
    const res = await send("Runtime.evaluate", { expression: `(async () => { ${body} })()`, awaitPromise: true, returnByValue: true, userGesture: true });
    if (res.result.exceptionDetails) throw new Error(res.result.exceptionDetails.exception?.description || res.result.exceptionDetails.text);
    return res.result.result.value;
  };
  const check = (ok, text, detail = "") => { checks.push(text); if (!ok) failures.push(`${text}${detail ? `: ${detail}` : ""}`); };
  await send("Runtime.enable");
  await send("Page.enable");
  await sleep(700);

  // Pomocné funkce ve stránce.
  const helpers = `
    const E = window.EditorObsahu, S = E.stav, wait = (ms) => new Promise((r) => setTimeout(r, ms));
    const key = (k) => document.querySelector('#obsah [data-key="' + k + '"]');
    const type = (el, value) => { el.value = value; el.dispatchEvent(new Event("input")); };
    const bar = (text) => [...document.querySelectorAll("#obsah .pruh button")].find((b) => b.textContent.trim() === text || b.title === text);
    const dialogButton = (text) => [...document.querySelectorAll("#dialog footer button")].find((b) => b.textContent.trim() === text);
    const opfs = async () => (await navigator.storage.getDirectory()).getDirectoryHandle("04-konverzace", { create: true });
    const read = async (rel) => { let d = await opfs(); const p = rel.split("/"); for (const x of p.slice(0, -1)) d = await d.getDirectoryHandle(x); return (await (await d.getFileHandle(p.at(-1))).getFile()).text(); };
    const ids = (rel) => S.files.get(rel).conv.turns.map((t) => t.id.split("-").pop()).join(" ");
  `;

  const first = await run(`return { welcome: document.querySelector(".uvod h1")?.textContent || "", picker: typeof showDirectoryPicker, api: typeof EditorObsahu };`);
  check(first.api === "object" && first.welcome !== "", "stránka se načte s úvodem", JSON.stringify(first));

  // Složka do OPFS a zapamatování (stejná databáze a klíč jako editor), pak znovunačtení.
  const files = contentFiles(CONTENT);
  await run(`${helpers}
    const top = await navigator.storage.getDirectory();
    for await (const [name] of top.entries()) await top.removeEntry(name, { recursive: true });
    const dir = await opfs();
    for (const rel of ${JSON.stringify(files)}) {
      const bytes = await (await fetch(rel.split("/").map(encodeURIComponent).join("/"))).arrayBuffer();
      const parts = rel.split("/"); let d = dir;
      for (const p of parts.slice(0, -1)) d = await d.getDirectoryHandle(p, { create: true });
      const w = await (await d.getFileHandle(parts.at(-1), { create: true })).createWritable(); await w.write(bytes); await w.close();
    }
    const db = await new Promise((res, rej) => { const r = indexedDB.open("editor-obsahu-04", 1); r.onupgradeneeded = () => r.result.createObjectStore("slozka"); r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error); });
    await new Promise((res, rej) => { const tx = db.transaction("slozka", "readwrite"); tx.objectStore("slozka").put(dir, "posledni"); tx.oncomplete = res; tx.onerror = () => rej(tx.error); });
    db.close();`);
  await send("Page.reload");
  let opened = null;
  for (let i = 0; i < 40 && !(opened && opened.loaded); i++) {
    await sleep(150);
    try { opened = await run(`const S = EditorObsahu.stav; return { loaded: S.loaded, files: S.files.size, source: S.report && S.report.source, errors: S.report ? S.report.errors.length : -1, warnings: S.report ? S.report.warnings.length : -1 };`); } catch { /* stránka se načítá */ }
  }
  check(opened && opened.loaded, "zapamatovaná složka se po znovunačtení otevře sama", JSON.stringify(opened));
  check(opened && opened.source === "unchanged" && opened.errors === 0, "složka repozitáře = obsah hry (otisk, žádná chyba)", JSON.stringify(opened));

  const rel = "hotel/01-pozdni-prijezd-s-firemni-rezervaci.txt";
  const live = await run(`${helpers}
    const rel = ${JSON.stringify(rel)};
    E.vybrat(rel, S.files.get(rel).conv.turns[0].id);
    const npc = key("npc"), original = npc.value;
    type(npc, ""); await wait(450);
    const holder = npc.closest(".pole");
    const out = { cls: holder.className, msg: holder.querySelector(".hlaseni").textContent, status: document.querySelector("#b-kontrola").textContent, replaced: S.report.replaced };
    E.zpet(); await wait(450);
    out.undone = key("npc").value === original && E.zmeny().length === 0 && document.querySelector("#b-kontrola").textContent.includes("Bez chyb");
    E.znovu(); out.redone = key("npc").value === ""; E.zpet();
    return out;`);
  check(live.cls.includes("chyba") && live.msg === "Chybí replika", "prázdná replika je červeně u pole", JSON.stringify(live));
  check(live.status.startsWith("1 chyba") && live.replaced.length === 1, "lišta i kontrola jako ve hře hlásí chybu (rozhovor ve vestavěné verzi)", JSON.stringify(live));
  check(live.undone && live.redone, "Zpět a Znovu vrátí text i stav kontroly");

  const saved = await run(`${helpers}
    const rel = ${JSON.stringify(rel)};
    const original = await read(rel);
    const cs = key("npc_cs"); const before = S.history.length;
    for (const ch of " Upraveno.") { cs.value += ch; cs.dispatchEvent(new Event("input")); }
    const steps = S.history.length - before;
    await E.ulozit();
    const after = await read(rel);
    const backups = []; for await (const [name] of (await (await opfs()).getDirectoryHandle("_zalohy")).entries()) backups.push(name);
    const backup = await read("_zalohy/" + backups[0] + "/" + rel);
    const a = original.split("\\n"), b = after.split("\\n");
    return { steps, changed: a.map((line, i) => line !== b[i]).filter(Boolean).length, sameLength: a.length === b.length, lines: a.length, backup: backup === original, dirty: E.zmeny().length, bom: after.charCodeAt(0) === 0xfeff, cr: after.includes("\\r") };`);
  check(saved.steps === 1, "psaní do jednoho pole je jeden krok Zpět", JSON.stringify(saved));
  check(saved.changed === 1 && saved.sameLength && saved.lines > 50 && !saved.bom && !saved.cr && saved.dirty === 0, "uložení změní jen upravený řádek (UTF-8 bez BOM, LF)", JSON.stringify(saved));
  check(saved.backup, "předchozí verze je v _zalohy/<datum>/", JSON.stringify(saved));

  const turns = await run(`${helpers}
    const rel = ${JSON.stringify(rel)}; const start = ids(rel);
    E.vybrat(rel, S.files.get(rel).conv.turns[0].id);
    bar("Přidat tah za").click(); const added = ids(rel); const selected = S.sel.turn.split("-").pop();
    bar("Posunout tah později").click(); const moved = ids(rel);
    bar("Duplikovat").click(); const copied = ids(rel);
    E.zpet(); E.zpet(); E.zpet();
    return { start, added, selected, moved, copied, undone: ids(rel) };`);
  const free = `T${Math.max(...turns.start.split(" ").map((t) => Number(t.slice(1)))) + 1}`;
  check(turns.added.split(" ")[1] === free && turns.selected === free, "nový tah za T1 dostane další volné číslo", JSON.stringify(turns));
  check(turns.moved.split(" ")[2] === free && turns.copied.split(" ").length === turns.start.split(" ").length + 2 && turns.undone === turns.start, "posun a kopie tahu, Zpět vrátí pořadí", JSON.stringify(turns));

  const fact = await run(`${helpers}
    const rel = ${JSON.stringify(rel)}; E.vybrat(rel, "");
    const column = [...document.querySelectorAll("table.udaje thead .klic")][1]; const old = column.textContent.slice(1, -1);
    column.querySelector("button").click(); await wait(30);
    [...document.querySelectorAll(".vyskakovaci button")].find((b) => b.textContent.startsWith("Přejmenovat")).click(); await wait(30);
    const input = document.querySelector("#dialog input"); input.value = "Spatne Jmeno"; dialogButton("Potvrdit").click(); await wait(30);
    const refused = document.querySelector("#dialog").open && document.querySelector("#dialog .hlaseni").textContent !== "";
    input.value = "zkusebni_udaj"; dialogButton("Potvrdit").click(); await wait(60);
    const json = JSON.stringify(S.files.get(rel).conv);
    const out = { old, refused, left: json.split("{" + old + "}").length - 1, now: json.split("{zkusebni_udaj}").length - 1, errors: S.issues.get(rel).errors.length };
    E.zpet(); out.back = Object.keys(S.files.get(rel).conv.variants[0]).includes(old);
    return out;`);
  check(fact.refused && fact.left === 0 && fact.now > 0 && fact.errors === 0 && fact.back, "přejmenování údaje karty přepíše {údaj} ve všech textech", JSON.stringify(fact));

  const wizard = await run(`${helpers}
    document.querySelector("#pridat-rozhovor button").click(); await wait(80);
    document.querySelector('#dialog input[name="prostredi"][value="restaurace"]').click(); await wait(20);
    document.querySelector('#dialog input[name="uroven"][value="B2+"]').click(); await wait(20);
    const title = document.querySelector("#dialog .pole input"); title.value = "Zkušební rozhovor průvodce"; title.dispatchEvent(new Event("input"));
    const summary = document.querySelector("#dialog .shrnuti-id").textContent;
    dialogButton("Vytvořit rozhovor").click(); await wait(150);
    const rel = S.sel.rel, conv = S.files.get(rel).conv;
    const known = [...new Set([...JSON.parse(document.getElementById("hra-data").textContent).conversations.map((c) => c.id)])];
    await E.ulozit(); await wait(400);
    const text = await read(rel);
    return { summary, rel, id: conv.id, reused: known.includes(conv.id), turnIds: conv.turns.every((t) => t.id.startsWith(conv.id + "-T")), errors: S.issues.get(rel).errors.length,
      folderErrors: S.report.errors.length, saved: text.includes("ROZHOVOR: " + conv.id), inCatalog: S.catalog.conversations.some((c) => c.id === conv.id) };`);
  check(/^CONV-RESTAURANT-B2P-\d\d$/.test(wizard.id) && !wizard.reused && wizard.turnIds, "průvodce dá novému rozhovoru volné ID a ID tahů", JSON.stringify(wizard));
  check(wizard.rel.startsWith("restaurace/") && wizard.saved && wizard.errors === 0 && wizard.folderErrors === 0 && wizard.inCatalog, "nový rozhovor se uloží a hra ho vezme bez chyby", JSON.stringify(wizard));

  const readOnly = await run(`${helpers}
    const files = [];
    const walk = async (dir, prefix) => { for await (const [name, entry] of dir.entries()) { if (entry.kind === "file") { const file = await entry.getFile(); files.push({ webkitRelativePath: "obsah/04-konverzace/" + prefix + name, arrayBuffer: () => file.arrayBuffer() }); } else await walk(entry, prefix + name + "/"); } };
    await walk(await opfs(), "");
    await E.nactiVybrane(files);
    E.vybrat("letiste/03-bezpecnostni-kontrola.txt", "");
    const title = key("title"); type(title, title.value + " (kopie)");
    const zip = new Uint8Array(await E.zip(E.zmeny().map((f) => ["04-konverzace/" + f.rel, E.text(f)])).arrayBuffer());
    const view = new DataView(zip.buffer), end = zip.length - 22;
    return { readOnly: S.readOnly, button: document.querySelector("#b-ulozit").textContent, newButton: document.querySelector("#pridat-rozhovor").textContent,
      zipStart: view.getUint32(0, true) === 0x04034b50, zipEnd: view.getUint32(end, true) === 0x06054b50, zipEntries: view.getUint16(end + 10, true) };`);
  check(readOnly.readOnly && readOnly.button.startsWith("Stáhnout změny") && readOnly.newButton === "", "výběr složky bez zápisu (Firefox) je jen pro čtení", JSON.stringify(readOnly));
  check(readOnly.zipStart && readOnly.zipEnd && readOnly.zipEntries === 1, "změny jdou stáhnout jako ZIP", JSON.stringify(readOnly));

  check(problems.length === 0, "konzole bez chyb a varování", problems.join(" | "));
} catch (error) {
  failures.push(`běh kontroly: ${error.message}`);
}

for (const failure of failures) console.log(`EDITOR CHYBA: ${failure}`);
console.log(`EDITOR ${failures.length ? "SELHAL" : "OK"}: ${checks.length - failures.length}/${checks.length} kontrol, ${path.basename(browser)}, ${((Date.now() - started) / 1000).toFixed(1)} s`);
done(failures.length ? 1 : 0);
