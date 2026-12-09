// Jádro webového editoru (obsah/04-konverzace/Editor obsahu.html, <script id="jadro">) v Node:
// třetí čtečka složky učitele vedle hry a Pythonu. Volá ho tools/conversation_parity.py --js.
//
//   node tools/conversation_parity_js.mjs --cases <soubor.json> --out <výsledek.json> [--writes <složka>]
//
// Pro každou složku z --cases (stejný soubor jako pro Python) spustí Jadro.loadFolder() a uloží
// katalog a hlášení. S --writes navíc každý rozhovor složky (i _sablona-rozhovoru.txt) přečte a znovu
// zapíše (Python porovná se svým zapisovačem) a ověří, že zapsaný text se přečte na stejný rozhovor.
// Kontroluje i SHA-256 jádra proti node:crypto.
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
export const EDITOR = path.join(ROOT, "obsah", "04-konverzace", "Editor obsahu.html");

export function loadCore(file = EDITOR) {
  const html = fs.readFileSync(file, "utf8");
  const found = /<script id="jadro">([\s\S]*?)<\/script>/.exec(html);
  if (!found) throw new Error(`${file}: chybí <script id="jadro">`);
  const sandbox = { TextDecoder, TextEncoder, module: { exports: {} } };
  vm.runInNewContext(found[1], sandbox, { filename: "Editor obsahu.html#jadro" });
  return sandbox.module.exports;
}

// Všechny soubory složky do hloubky 2 (jako výběr složky v prohlížeči), cesty s lomítky.
export function listFiles(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.isFile()) out.push(entry.name);
    else if (entry.isDirectory()) {
      for (const sub of fs.readdirSync(path.join(dir, entry.name), { withFileTypes: true })) {
        if (sub.isFile()) out.push(`${entry.name}/${sub.name}`);
      }
    }
  }
  return out;
}

export function readFolder(core, dir) {
  return core.sourceFiles(listFiles(dir)).map((rel) => [rel, ...core.readBytes(new Uint8Array(fs.readFileSync(path.join(dir, rel))))]);
}

function shaProblems(core) {
  const problems = [];
  const samples = ["", "abc", "a".repeat(55), "b".repeat(56), "c".repeat(64), "d".repeat(119), "Žluťoučký kůň \u{1f600}\x1e", "x".repeat(100000)];
  for (const text of samples) {
    const expected = crypto.createHash("sha256").update(text, "utf8").digest("hex");
    if (core.sha256(text) !== expected) problems.push(`SHA-256 textu délky ${text.length}: ${core.sha256(text)} ≠ ${expected}`);
  }
  return problems;
}

function writes(core, dir) {
  const out = {}, problems = [];
  const files = core.sourceFiles(listFiles(dir)).filter((rel) => rel !== core.THEORY && !rel.endsWith("/" + core.ENV_FILE));
  if (fs.existsSync(path.join(dir, "_sablona-rozhovoru.txt"))) files.push("_sablona-rozhovoru.txt");
  for (const rel of files) {
    const [text, error] = core.readBytes(new Uint8Array(fs.readFileSync(path.join(dir, rel))));
    if (error) continue;
    const env = rel.includes("/") ? rel.split("/")[0] : "hotel";
    const conv = core.parseConversation(text, env, rel);
    const written = core.writeConversation(conv);
    out[rel] = written;
    const again = core.parseConversation(written, env, rel);
    delete conv.source;
    delete again.source;
    if (JSON.stringify(conv) !== JSON.stringify(again)) problems.push(`${rel}: zapsaný rozhovor se nepřečte stejně`);
  }
  return [out, problems];
}

function main(argv) {
  const args = {};
  for (let i = 0; i < argv.length; i += 2) args[argv[i].replace(/^--/, "")] = argv[i + 1];
  const core = loadCore();
  const data = JSON.parse(fs.readFileSync(args.cases, "utf8"));
  const builtin = JSON.parse(fs.readFileSync(data.builtin, "utf8"));
  const plain = { ...builtin };
  delete plain.source_sha256;
  const result = { cases: {}, writes: {}, problems: shaProblems(core), ms: 0 };
  const started = performance.now();
  for (const item of data.cases) {
    const [catalog, report] = core.loadFolder(readFolder(core, item.dir), item.plain ? plain : builtin, item.dir);
    result.cases[item.name] = { catalog, report };
  }
  result.ms = Math.round(performance.now() - started);
  if (args.writes) {
    const [written, problems] = writes(core, args.writes);
    result.writes = written;
    result.problems.push(...problems);
  }
  fs.writeFileSync(args.out, JSON.stringify(result));
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main(process.argv.slice(2));
