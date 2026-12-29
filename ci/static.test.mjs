import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { gzip, brotli } from "./harness.mjs";

const PROJECT = "project";
const OPTIONAL = [];
const read = (f) => fs.readFileSync(f, "utf8");

function walk(dir, out = []) {
  if (fs.existsSync(path.join(dir, ".gdignore"))) return out;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.name.startsWith(".") || e.name === "addons") continue;
    if (e.isDirectory()) walk(p, out); else out.push(p);
  }
  return out;
}

test("project.godot is valid", () => {
  const cfg = read(path.join(PROJECT, "project.godot"));
  assert.match(cfg, /config_version=5/);
  assert.match(cfg, /config\/features=PackedStringArray\("4\.7"/, "engine version matches the pinned CI version");
  const main = cfg.match(/run\/main_scene="res:\/\/([^"]+)"/);
  assert.ok(main && fs.existsSync(path.join(PROJECT, main[1])), "main scene exists");
});

test("web export preset excludes addons and tests", () => {
  const cfg = read(path.join(PROJECT, "export_presets.cfg"));
  assert.match(cfg, /name="Web"/);
  const ex = cfg.match(/^exclude_filter="([^"]*)"/m)[1];
  assert.ok(ex.includes("addons/*") && ex.includes("tests/*"));
});

test("all res:// references resolve", () => {
  const missing = [];
  for (const f of [...walk(PROJECT), path.join(PROJECT, "project.godot")]) {
    if (!/\.(gd|tscn|tres|godot|gdshader)$/.test(f)) continue;
    for (const m of read(f).matchAll(/"(res:\/\/([^"\n%*{]+\.[a-z0-9]+))"/g)) {
      if (OPTIONAL.some((o) => m[2].startsWith(o))) continue;
      if (!fs.existsSync(path.join(PROJECT, m[2]))) missing.push(f + " -> " + m[1]);
    }
  }
  assert.deepEqual(missing, []);
});

test("no licensed editor addon is tracked", () => {
  let files = [];
  try { files = execFileSync("git", ["ls-files"], { encoding: "utf8" }).split("\n"); } catch { return; }
  assert.deepEqual(files.filter((f) => /gdai/i.test(f)), []);
});

test("shell scripts parse", () => {
  for (const f of ["export-web.sh", "deploy/prepare.sh", "deploy/upload.sh"]) execFileSync("bash", ["-n", f]);
});

test("deploy manifest and upload script builders work", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "deploy-"));
  for (const f of fs.readdirSync("deploy")) if (/\.(py|js|txt)$/.test(f)) fs.copyFileSync("deploy/" + f, path.join(tmp, f));
  fs.mkdirSync(path.join(tmp, "public"));
  fs.writeFileSync(path.join(tmp, "public/index.html"), "<html></html>");
  fs.writeFileSync(path.join(tmp, "public/index.wasm.br"), "x");
  execFileSync("python3", ["make_deploy.py", "salt"], { cwd: tmp });
  const man = JSON.parse(read(path.join(tmp, "manifest.json")));
  assert.equal(man["/index.html"].size, 13);
  assert.equal(JSON.parse(read(path.join(tmp, "types.json")))[man["/index.html"].hash], "text/html");
  fs.writeFileSync(path.join(tmp, "r3.json"), JSON.stringify({ result: { jwt: "dummy" } }));
  execFileSync("python3", ["make_script.py"], { cwd: tmp });
  const name = read("deploy/wrangler.toml").match(/^name = "([^"]+)"/m)[1];
  assert.ok(read(path.join(tmp, "deploy.js")).includes(name));
  fs.rmSync(tmp, { recursive: true });
});

async function loadWorker() {
  const src = read("deploy/worker.js");
  return (await import("data:text/javascript;base64," + Buffer.from(src).toString("base64"))).default;
}

test("worker serves precompressed wasm and passes other assets through", async () => {
  const w = await loadWorker();
  const files = { "/index.wasm.br": brotli("wasm"), "/index.wasm.gz": gzip("wasm"), "/index.js": "js" };
  const env = { ASSETS: { fetch: async (r) => { const p = new URL(r.url).pathname; return p in files ? new Response(files[p], { headers: { etag: '"e"' } }) : new Response("nf", { status: 404 }); } } };
  const get = (p, ae) => w.fetch(new Request("https://x.test" + p, { headers: { "accept-encoding": ae } }), env, {});
  const br = await get("/index.wasm", "gzip, br");
  assert.equal(br.headers.get("content-encoding"), "br");
  assert.equal(br.headers.get("content-type"), "application/wasm");
  assert.equal(br.headers.get("etag"), '"e"');
  assert.equal(br.headers.get("vary"), "accept-encoding");
  assert.equal((await get("/index.wasm", "gzip")).headers.get("content-encoding"), "gzip");
  assert.equal(await (await get("/index.js", "")).text(), "js");
  delete files["/index.wasm.br"];
  assert.equal((await get("/index.wasm", "br")).status, 404);
});
