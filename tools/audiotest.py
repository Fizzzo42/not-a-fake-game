# /// script
# dependencies = ["playwright==1.55.0"]
# ///
# Verifies web audio really plays: AudioContext running + measurable RMS at the destination.
# usage: DISPLAY=:9 PULSE_SERVER=unix:$XDG_RUNTIME_DIR/pulse/native uv run tools/audiotest.py URL
# (Firefox: the box's Chrome never finishes AudioWorklet.addModule, so it cannot be used for audio checks)
import asyncio, sys, json
from playwright.async_api import async_playwright
INIT = r"""
(() => {
  const A = window.AudioContext || window.webkitAudioContext;
  window.__au = {ctxs: [], starts: 0, peak: 0, samples: []};
  const origConnect = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function(dest, ...rest) {
    try {
      if (dest instanceof AudioDestinationNode) {
        const ctx = dest.context;
        if (!ctx.__an) { ctx.__an = ctx.createAnalyser(); ctx.__an.fftSize = 2048; }
        origConnect.call(this, ctx.__an);
      }
    } catch (e) {}
    return origConnect.call(this, dest, ...rest);
  };
  const W = function(...a) { const c = new A(...a); window.__au.ctxs.push(c); return c; };
  W.prototype = A.prototype; window.AudioContext = W; window.webkitAudioContext = W;
  const os = AudioBufferSourceNode.prototype.start;
  AudioBufferSourceNode.prototype.start = function(...a) { window.__au.starts++; return os.apply(this, a); };
  window.__au.wl = []; window.__au.mods = [];
  const AW = window.AudioWorkletNode;
  if (AW) { window.AudioWorkletNode = function(c, name, opts) { const n = new AW(c, name, opts); window.__au.wl.push(name); return n; }; window.AudioWorkletNode.prototype = AW.prototype; }
  const am = AudioWorklet.prototype.addModule;
  AudioWorklet.prototype.addModule = function(u, ...r) { window.__au.mods.push(String(u)); return am.call(this, u, ...r).then(v => { window.__au.mods.push('ok'); return v; }, e => { window.__au.mods.push('ERR ' + e); throw e; }); };
  setInterval(() => {
    for (const c of window.__au.ctxs) {
      if (!c.__an) continue;
      const d = new Float32Array(2048); c.__an.getFloatTimeDomainData(d);
      let s = 0; for (const v of d) s += v * v; const rms = Math.sqrt(s / d.length);
      window.__au.peak = Math.max(window.__au.peak, rms); window.__au.last = rms;
    }
  }, 100);
})();
"""
async def main():
    url = sys.argv[1]
    async with async_playwright() as p:
        b = await p.firefox.launch(headless=False, firefox_user_prefs={"media.autoplay.default": 0, "media.autoplay.blocking_policy": 0, "webgl.force-enabled": True})
        ctx = await b.new_context(viewport={"width": 390, "height": 844})
        pg = await ctx.new_page()
        pg.on("console", lambda m: print("CONSOLE", m.text[:300]))
        await pg.add_init_script(INIT)
        await pg.goto(url)
        for _ in range(120):
            if await pg.evaluate("!!window.__nafg"): break
            await pg.wait_for_timeout(500)
        await pg.wait_for_timeout(1500)
        async def rep(tag):
            r = await pg.evaluate("JSON.stringify({wl: window.__au.wl, mods: window.__au.mods, t: window.__au.ctxs.map(c=>c.currentTime), g: window.__nafg && window.__nafg.au, states: window.__au.ctxs.map(c=>c.state), starts: window.__au.starts, peak: window.__au.peak, last: window.__au.last})")
            print(tag, r, flush=True); return json.loads(r)
        await rep("before gesture")
        await pg.mouse.click(195, 500); await pg.wait_for_timeout(2500)
        await rep("after tap (menu music)")
        await pg.evaluate("window.__au.peak = 0")
        await pg.mouse.click(195, 780); await pg.wait_for_timeout(3000)
        r = await rep("after more taps")
        ok = any(s == "running" for s in r["states"]) and r["peak"] > 0.003
        print("AUDIO PASS" if ok else "AUDIO FAIL")
        await b.close()
asyncio.run(main())
