# /// script
# dependencies = ["brotli"]
# ///
import brotli, gzip, sys
src = sys.argv[1]; d = open(src,'rb').read()
open(src+'.br','wb').write(brotli.compress(d, quality=11, mode=brotli.MODE_GENERIC))
open(src+'.gz','wb').write(gzip.compress(d, 9))
print("done")
