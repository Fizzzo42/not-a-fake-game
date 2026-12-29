#!/usr/bin/env python3
"""Install the pinned Godot editor (and only the web export template) for CI.

The Godot engine version is pinned here on purpose: engine upgrades are manual.
The web template is pulled out of the official .tpz with HTTP range requests,
so CI does not download the full 1.2 GB archive.
"""
import hashlib, io, os, sys, urllib.request, zipfile

VERSION = "4.7.2"
BASE = f"https://github.com/godotengine/godot/releases/download/{VERSION}-stable/"
EDITOR = f"Godot_v{VERSION}-stable_linux.x86_64"
EDITOR_SHA512 = "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65"
TEMPLATE = "web_nothreads_release.zip"
TEMPLATE_SHA256 = "d3ee2f08cef0cf3cf6678a6355a92a8db48ccdd35cbd2e8bfd5f0e8a0b4032a0"


def get(url, rng=None):
    req = urllib.request.Request(url, headers={"Range": rng} if rng else {})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.read(), r.geturl(), r.headers
        except OSError:
            if attempt == 3:
                raise


class RangeFile(io.RawIOBase):
    def __init__(self, url):
        _, self.url, h = get(url, "bytes=0-0")
        self.size = int(h["Content-Range"].split("/")[1])
        self.pos = 0

    def readable(self): return True
    def seekable(self): return True
    def tell(self): return self.pos

    def seek(self, off, whence=0):
        self.pos = off + (0 if whence == 0 else self.pos if whence == 1 else self.size)
        return self.pos

    def readinto(self, b):
        n = min(len(b), self.size - self.pos)
        if n <= 0:
            return 0
        data = get(self.url, f"bytes={self.pos}-{self.pos + n - 1}")[0]
        b[: len(data)] = data
        self.pos += len(data)
        return len(data)


def main():
    dest = os.path.abspath(sys.argv[1])
    want_tpl = "--web" in sys.argv
    os.makedirs(dest, exist_ok=True)
    exe = os.path.join(dest, "godot")
    if not os.path.exists(exe):
        data = get(BASE + EDITOR + ".zip")[0]
        assert hashlib.sha512(data).hexdigest() == EDITOR_SHA512, "Godot checksum mismatch"
        with open(exe, "wb") as f:
            f.write(zipfile.ZipFile(io.BytesIO(data)).read(EDITOR))
        os.chmod(exe, 0o755)
    if want_tpl:
        tpl = os.path.join(dest, TEMPLATE)
        if not os.path.exists(tpl):
            z = zipfile.ZipFile(io.BufferedReader(RangeFile(BASE + f"Godot_v{VERSION}-stable_export_templates.tpz"), 1 << 20))
            data = z.read("templates/" + TEMPLATE)
            assert hashlib.sha256(data).hexdigest() == TEMPLATE_SHA256, "template checksum mismatch"
            open(tpl, "wb").write(data)
        tdir = os.path.expanduser(f"~/.local/share/godot/export_templates/{VERSION}.stable")
        os.makedirs(tdir, exist_ok=True)
        open(os.path.join(tdir, TEMPLATE), "wb").write(open(tpl, "rb").read())
        open(os.path.join(tdir, "version.txt"), "w").write(f"{VERSION}.stable\n")
    print("Godot ready in", dest)


main()
