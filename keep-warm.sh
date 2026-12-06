#!/usr/bin/env bash
# Keep the model's PLE n-gram table (about 19 GB, read from disk on every token) in the page cache.
# A cold cache halves decode speed (measured 7 Dec: 244 code / 164 prose cold, 717 / 368 warm).
# usage: keep-warm.sh MODEL_DIR [SECONDS]   (reads the shards that hold the table, then every SECONDS, default 300)
set -u
D="${1:?model dir}"; S="${2:-300}"
FILES=$(python3 -c "import json,sys; m=json.load(open(sys.argv[1]+'/model.safetensors.index.json'))['weight_map']; print(' '.join(sorted({sys.argv[1]+'/'+v for k,v in m.items() if 'ngram_embedding' in k})))" "$D")
while true; do cat $FILES > /dev/null; sleep "$S"; done
