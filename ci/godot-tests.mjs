// Runs the headless Godot regression suite with an isolated user:// directory.
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const GODOT = process.env.GODOT || "godot";
const PROJECT = "project";
// Each entry: args passed to Godot and a regex the output must contain.
const SUITE = [
  { name: "regression", args: ["-s", "res://tests/ci_test.gd"], expect: /CI TESTS: \d+ checks, 0 failures/ },
];
const BAD = /SCRIPT ERROR|Parse Error|Failed to load script|Invalid call|Cannot open file|Failed loading resource/;

function walk(dir, out = []) {
  if (fs.existsSync(path.join(dir, ".gdignore"))) return out;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.name.startsWith(".") || e.name === "addons") continue;
    if (e.isDirectory()) walk(p, out); else if (e.name.endsWith(".gd")) out.push("res://" + path.relative(PROJECT, p).split(path.sep).join("/"));
  }
  return out;
}

function godot(args, { timeout = 300, env = {} } = {}) {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "godot-user-"));
  const r = spawnSync(GODOT, ["--headless", "--path", PROJECT, ...args], {
    encoding: "utf8", timeout: timeout * 1000, killSignal: "SIGKILL", maxBuffer: 64 << 20,
    env: { ...process.env, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home, ...env },
  });
  fs.rmSync(home, { recursive: true, force: true });
  if (r.error && r.error.code === "ENOENT") { console.error("Godot not found. Put Godot 4.7 on PATH or set GODOT."); process.exit(1); }
  return { code: r.status, out: (r.stdout || "") + (r.stderr || "") };
}

let failed = 0;
function report(name, ok, out, t0) {
  console.log((ok ? "PASS " : "FAIL ") + name + " (" + ((Date.now() - t0) / 1000).toFixed(1) + "s)");
  if (!ok) {
    failed++;
    const lines = out.split("\n");
    const keep = new Set();
    lines.forEach((l, i) => { if (/FAIL|ERROR|BROKEN|Error|IMPOSSIBLE/.test(l)) for (let k = i; k < i + 5 && k < lines.length; k++) keep.add(k); });
    console.log((keep.size ? [...keep].slice(0, 80).map((k) => lines[k]) : lines.slice(-40)).join("\n"));
  }
  else if (process.env.VERBOSE) console.log(out);
}

let t0 = Date.now();
const imp = godot(["--import"], { timeout: 600 });
report("import project", imp.code === 0, imp.out, t0);

// Compile every GDScript inside a running tree so autoloads resolve.
t0 = Date.now();
const scripts = walk(PROJECT);
const checker = path.join(PROJECT, "zz_ci_check.gd");
fs.writeFileSync(checker, "extends SceneTree\nfunc _initialize() -> void:\n\tvar bad := 0\n\tfor p in OS.get_cmdline_user_args():\n\t\tvar s = load(p)\n\t\tif s == null or not s.can_instantiate():\n\t\t\tprint(\"BROKEN \", p)\n\t\t\tbad += 1\n\tprint(\"CHECKED \", OS.get_cmdline_user_args().size())\n\tquit(1 if bad else 0)\n");
const chk = godot(["-s", "res://zz_ci_check.gd", "--", ...scripts]);
for (const f of [checker, checker + ".uid"]) fs.rmSync(f, { force: true });
report("compile " + scripts.length + " scripts", chk.code === 0 && chk.out.includes("CHECKED " + scripts.length) && !BAD.test(chk.out), chk.out, t0);

if (!process.argv.includes("--check")) {
  for (const s of SUITE) {
    if (process.env.ONLY && !s.name.includes(process.env.ONLY)) continue;
    t0 = Date.now();
    const r = godot(s.args, s);
    let ok = r.code === 0 && s.expect.test(r.out) && !BAD.test(r.out) && !/^FAIL\b/m.test(r.out);
    if (ok && s.verify) { try { s.verify(r.out); } catch (e) { ok = false; r.out += "\n" + e.message; } }
    report(s.name, ok, r.out, t0);
  }
}
if (failed) { console.error(failed + " Godot check(s) failed"); process.exit(1); }
