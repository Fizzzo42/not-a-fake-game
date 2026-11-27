// Not A Fake Game Worker (name derived from project.godot config/name): serves static assets; /index.wasm is served from a precompressed copy
// (raw wasm is ~39.5 MB > 25 MiB per-asset limit) with Content-Encoding br/gzip and encodeBody:"manual".
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/index.wasm") {
      const ae = request.headers.get("accept-encoding") || "";
      const br = /\bbr\b/.test(ae);
      const asset = await env.ASSETS.fetch(new Request(new URL(br ? "/index.wasm.br" : "/index.wasm.gz", url)));
      if (!asset.ok) return asset;
      const h = new Headers({ "content-type": "application/wasm", "content-encoding": br ? "br" : "gzip",
        "vary": "accept-encoding", "cache-control": "public, max-age=3600" });
      const et = asset.headers.get("etag"); if (et) h.set("etag", et);
      return new Response(asset.body, { status: 200, headers: h, encodeBody: "manual" });
    }
    return env.ASSETS.fetch(request);
  },
};
