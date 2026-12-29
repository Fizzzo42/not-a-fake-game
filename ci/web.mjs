// Serves build/web through the real Worker handler and boots it in Chromium.
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import assert from "node:assert/strict";
import { assetsBinding, serve, launch, openPage, until, brotli, gzip } from "./harness.mjs";

export async function startGame(dir = "build/web") {
  for (const f of ["index.html", "index.js", "index.wasm", "index.pck"]) assert.ok(fs.existsSync(dir + "/" + f), "missing " + f + " (run npm run build)");
  const wasm = fs.readFileSync(dir + "/index.wasm");
  const assets = assetsBinding(dir, { overrides: { "/index.wasm.br": { body: brotli(wasm) }, "/index.wasm.gz": { body: gzip(wasm) } } });
  const worker = (await import("data:text/javascript;base64," + fs.readFileSync("deploy/worker.js").toString("base64"))).default;
  const srv = await serve((r) => worker.fetch(r, { ASSETS: assets }, {}));
  const browser = await launch();
  return {
    url: srv.url,
    async open(kind, p = "/", opts = {}) {
      const t = await openPage(browser, kind, { timeout: 30000, ...opts });
      const seen = {};
      t.page.on("response", (r) => { seen[new URL(r.url()).pathname] = r.status(); });
      const res = await t.page.goto(srv.url + p);
      assert.equal(res.status(), 200);
      await until(() => seen["/index.wasm"] === 200 && seen["/index.pck"] === 200, "engine download", 60000);
      t.state = async (key) => t.page.evaluate((k) => { const v = window[k]; return v == null ? null : typeof v === "string" ? JSON.parse(v) : v; }, key);
      t.waitState = (key, pred, msg, ms = 90000) => until(async () => { const s = await t.state(key); return s && pred(s) ? s : null; }, msg, ms);
      t.finish = async () => {
        await t.page.waitForTimeout(500);
        assert.ok(await t.page.locator("canvas").isVisible(), "canvas visible");
        const shot = await t.page.screenshot();
        assert.ok(shot.length > 5000, "canvas rendered something");
        t.assertClean();
        assert.deepEqual(t.logs.filter((l) => /SCRIPT ERROR|USER ERROR|USER SCRIPT ERROR/.test(l)), []);
        await t.close();
      };
      return t;
    },
    async stop() { await browser.close(); await srv.close(); },
  };
}
