#!/usr/bin/env bash
# Serve our model with qwengine on one RTX 5090: Qwen's 7 Dec MTP head (DRAFTER=dflash2 for the DFlash2 drafter), 524,288-token context, OpenAI API on 127.0.0.1:${PORT:-8004}.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; Q="$HERE/qwengine"
MODEL_DIR="${MODEL_DIR:-$HERE/models/Qwen4-35B-A3B-BE-NVFP4}"; DRAFT_DIR="${DRAFT_DIR:-$HERE/models/Qwen4-35B-A3B-Dflash2}"
MTP_DIR="${MTP_DIR:-$MODEL_DIR-mtp1207}"
if [ "${DRAFTER:-mtp}" = dflash2 ]; then DIR="$MODEL_DIR"; SPEC=(--dflash-dir "$DRAFT_DIR"); else DIR="$MTP_DIR"; SPEC=(); fi
"$HERE/keep-warm.sh" "$MODEL_DIR" 300 &   # PLE table in page cache: cold cache halves decode speed
export LD_LIBRARY_PATH="$Q/.cuda-toolkit/nvidia/cu13/lib:${LD_LIBRARY_PATH:-}"
exec "$Q/build/apps/qwengine-serve" --model-dir "$DIR" "${SPEC[@]}" \
  --host 127.0.0.1 --port "${PORT:-8004}" --model-id "${MODEL_ID:-qwen4-be}" --ctx "${CTX:-524288}"
