#!/usr/bin/env bash
# usage: JWT=<upload-session jwt> ./upload.sh hash1 hash2 ...   (one bucket per call); prints API response
set -euo pipefail; cd "$(dirname "$0")"
ACC=${ACC:-152ee9fe65a1981de949a23ad7f7fbeb}
args=(); for h in "$@"; do t=$(python3 -c "import json,sys;print(json.load(open('types.json'))[sys.argv[1]])" "$h"); args+=(-F "$h=@b64/$h;filename=$h;type=$t"); done
curl -sS -X POST "https://api.cloudflare.com/client/v4/accounts/$ACC/workers/assets/upload?base64=true" -H "Authorization: Bearer $JWT" "${args[@]}"; echo
