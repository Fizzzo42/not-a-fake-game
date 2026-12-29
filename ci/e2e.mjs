import assert from "node:assert/strict";
import { startGame } from "./web.mjs";
const K = "__nafg";
const g = await startGame();
try {
  const m = await g.open("mobile", "/", { context: { isMobile: false, hasTouch: false } });
  assert.equal(await m.page.title(), "Not A Fake Game");
  const s = await m.waitState(K, () => true, "boot");
  assert.ok(s.profile && s.state === "run", "fresh player starts in level 1");
  await m.page.waitForTimeout(2500);
  await m.page.mouse.move(195, 600); await m.page.mouse.down(); await m.page.mouse.move(250, 600, { steps: 5 });
  await m.waitState(K, (n) => n.started && n.d > 0, "drag starts run", 30000);
  await m.page.mouse.up();
  await m.page.waitForTimeout(3000);
  await m.page.reload();
  await m.waitState(K, (n) => n.state === "menu", "returning player lands in hub");
  await m.page.waitForTimeout(3000);
  await m.page.mouse.click(195, 742);
  await m.waitState(K, (n) => n.state === "run", "PLAY starts a level", 30000);
  await m.finish();

  const d = await g.open("desktop", "/?autotest=1", { context: { viewport: { width: 960, height: 600 } } });
  await d.waitState(K, (n) => n.state === "run" && n.d > 20, "autotest run advances", 120000);
  await d.finish();
  console.log("PASS web smoke");
} finally { await g.stop(); }
