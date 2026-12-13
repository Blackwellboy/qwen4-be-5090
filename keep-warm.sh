#!/usr/bin/env bash
# Keep the model's PLE n-gram table (about 19 GB, read from disk on every token) in the page cache.
# A cold cache halves decode speed (measured 7 Dec: 244 code / 164 prose cold, 717 / 368 warm).
# usage: keep-warm.sh MODEL_DIR [SECONDS]   (reads the shards that hold the table, then every SECONDS, default 300)
# Pass --once instead of SECONDS for a single warm-up.
set -euo pipefail
# Keep the script name visible to process supervisors after exec.
exec python3 - "${1:?model dir}" "${2:-300}" "$0" <<'PYTHON'
import json, subprocess, sys, time
from pathlib import Path

model = Path(sys.argv[1]).resolve()
interval = sys.argv[2]
if interval != "--once" and (not interval.isdecimal() or int(interval) <= 0):
    sys.exit("expected positive seconds or --once")
with (model / "model.safetensors.index.json").open() as f:
    weights = json.load(f)["weight_map"]
files = sorted({model / v for k, v in weights.items() if "ngram_embedding" in k})
if not files:
    sys.exit("no ngram_embedding shards in model index")
while True:
    subprocess.run(["cat", "--", *files], stdout=subprocess.DEVNULL, check=True)
    if interval == "--once":
        break
    time.sleep(int(interval))
PYTHON
