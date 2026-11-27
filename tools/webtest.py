# /// script
# dependencies = ["playwright==1.55.0"]
# ///
# usage: uv run tools/webtest.py URL PREFIX  -> screenshots-share/web_PREFIX_*.png, PASS/FAIL lines
import asyncio, sys, json
from playwright.async_api import async_playwright
URL = sys.argv[1].rstrip('/'); PFX = sys.argv[2]; OUT = "/workspace/not-a-fake-game/screenshots-share"
res = []
def ok(n, c, info=""):
    res.append(c); print(("PASS " if c else "FAIL ") + n, info, flush=True)
async def st(pg):
    s = await pg.evaluate("window.__nafg ? JSON.stringify(window.__nafg) : null")
    return json.loads(s) if s else None
async def main():
    async with async_playwright() as p:
        # ANGLE on Mesa GL (via the Xvfb display); SwiftShader mis-renders moving instanced meshes, real GPUs are fine.
        b = await p.chromium.launch(executable_path="/opt/google/chrome/chrome", headless=False, args=["--use-gl=angle", "--use-angle=gl", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required"])
        # 1) phone-sized, fresh profile -> auto profile -> straight into L1 -> drag starts
        ctx = await b.new_context(viewport={"width": 390, "height": 844}, has_touch=False)
        pg = await ctx.new_page()
        logs = []
        pg.on("console", lambda m: logs.append(m.text))
        r = await pg.goto(URL + "/", wait_until="load")
        ok("index loads", r.status == 200, r.status)
        s = None
        for _ in range(240):
            s = await st(pg)
            if s: break
            await pg.wait_for_timeout(500)
        ok("engine boots + state probe", s is not None, s)
        await pg.wait_for_timeout(2500)
        await pg.screenshot(path=f"{OUT}/web_{PFX}_first.png")
        ok("fresh player gets auto profile", s and s["profile"], s)
        ok("fresh player lands straight in level 1", s and s["state"] == "run", s)
        await pg.mouse.move(195, 600); await pg.mouse.down(); await pg.mouse.move(250, 600, steps=5)
        await pg.wait_for_timeout(1500); await pg.mouse.up()
        s = await st(pg)
        ok("hold & drag starts the run", s and s.get("started"), s)
        await pg.screenshot(path=f"{OUT}/web_{PFX}_firstrun.png")
        # returning player -> city hub (state menu); drag pans the town; PLAY button starts the next level
        await pg.reload(wait_until="load")
        s = None
        for _ in range(240):
            s = await st(pg)
            if s and s["state"] == "menu": break
            await pg.wait_for_timeout(500)
        ok("returning player lands in the city hub", s and s["state"] == "menu", s)
        await pg.wait_for_timeout(3000)
        s = await st(pg)
        print("hub draw calls:", s and s["draws"], "fps:", s and s["fps"])
        await pg.screenshot(path=f"{OUT}/web_{PFX}_hub.png")
        await pg.mouse.move(300, 420); await pg.mouse.down()
        for k in range(12):
            await pg.mouse.move(300 - k * 18, 420 + k * 6); await pg.wait_for_timeout(16)
        await pg.mouse.up(); await pg.wait_for_timeout(1500)
        await pg.screenshot(path=f"{OUT}/web_{PFX}_hub_drag.png")
        s = await st(pg)
        ok("hub still alive after drag", s and s["state"] == "menu", s)
        await pg.mouse.click(195, 742); await pg.wait_for_timeout(2500)
        s = await st(pg)
        ok("PLAY in hub starts a level", s and s["state"] == "run", s)
        await pg.screenshot(path=f"{OUT}/web_{PFX}_play_from_hub.png")
        title = await pg.title()
        ok("page title", title == "Not A Fake Game", title)
        await ctx.close()
        # 2) autotest run of level 1 (bot steering) -> must start running and finish
        ctx = await b.new_context(viewport={"width": 390, "height": 844})
        pg = await ctx.new_page()
        pg.on("console", lambda m: logs.append(m.text))
        await pg.goto(URL + "/?autotest=1", wait_until="load")
        s = None
        for _ in range(240):
            s = await st(pg)
            if s and s["state"] == "run": break
            await pg.wait_for_timeout(500)
        ok("autotest level starts", s and s["state"] == "run", s)
        shots = 0; maxd = 0; fps = []; draws = []
        for i in range(150):
            await pg.wait_for_timeout(500)
            s = await st(pg)
            if not s: continue
            maxd = max(maxd, s["d"]); fps.append(s["fps"]); draws.append(s["draws"])
            if i in (8, 16, 30) or (s["sim"] == 1 and shots < 4):
                await pg.screenshot(path=f"{OUT}/web_{PFX}_run{i}.png"); shots += 1
            if s["state"] == "result": break
        ok("squad runs forward", maxd > 50, f"max d={maxd:.0f}")
        ok("level reaches result screen", s and s["state"] == "result", s)
        await pg.screenshot(path=f"{OUT}/web_{PFX}_result.png")
        print("fps samples (software GL, not representative):", fps[-6:], "draw calls:", draws[-6:])
        errs = [l for l in logs if "ERROR" in l or "error" in l.lower()]
        ok("no script errors in console", not errs, errs[:5])
        await b.close()
    print("ALL PASS" if all(res) else "SOME FAILED")
asyncio.run(main())
