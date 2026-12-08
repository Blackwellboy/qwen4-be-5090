#!/usr/bin/env bash
# Build qwengine (github.com/satellitedown/qwengine, Apache-2.0) at the commit we tested, with CUDA 13.4 from NVIDIA's pip
# wheels in a private folder (no system CUDA change), and download our model. Linux x86_64, RTX 5090 (sm_120a), driver >= 580.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$HERE"
QWENGINE_COMMIT=8d8d559
MODEL_DIR="${MODEL_DIR:-$HERE/models/Qwen4-35B-A3B-BE-NVFP4}"; DRAFT_DIR="${DRAFT_DIR:-$HERE/models/Qwen4-35B-A3B-Dflash2}"
MTP_DIR="${MTP_DIR:-$MODEL_DIR-mtp1207}"; DRAFTER="${DRAFTER:-mtp}"   # mtp (default, Qwen's 7 Dec MTP head) or dflash2
QWEN_REV=e45bb9529f2e6c3f4c2c91984926a3e1619f296d                     # Qwen/Qwen4-35B-A3B with the updated MTP head
[ -d qwengine ] || git clone https://github.com/satellitedown/qwengine qwengine
cd qwengine && git checkout -q "$QWENGINE_COMMIT"
python3 -m pip install -q --target .cuda-toolkit --no-deps nvidia-cuda-nvcc==13.4.92 nvidia-cuda-crt==13.4.92 nvidia-nvvm==13.4.92 \
  nvidia-cuda-runtime==13.4.92 nvidia-cuda-cccl==13.3.4.3.1 nvidia-nvtx==13.4.92 nvidia-cublas==13.8.0.4
C="$PWD/.cuda-toolkit/nvidia/cu13"
ln -sfn lib "$C/lib64"; ln -sfn libcudart.so.13 "$C/lib/libcudart.so"; ln -sfn libcublasLt.so.13 "$C/lib/libcublasLt.so"; ln -sfn libcublas.so.13 "$C/lib/libcublas.so"
PATH="$C/bin:$PATH" cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_CUDA_COMPILER="$C/bin/nvcc" -DCUDAToolkit_ROOT="$C"
PATH="$C/bin:$PATH" cmake --build build -j"$(nproc)"
cd "$HERE"
command -v hf >/dev/null || python3 -m pip install -q 'huggingface_hub[hf_xet]'
hf download BlackwellBoy/Qwen4-35B-A3B-BE-NVFP4 --local-dir "$MODEL_DIR"
if [ "$DRAFTER" = dflash2 ]; then
  hf download RadixArk/Qwen4-35B-A3B-Dflash2 --local-dir "$DRAFT_DIR"
elif [ ! -f "$MTP_DIR/mtp-1207.safetensors" ]; then
  # Qwen's updated MTP head (31 mtp.* tensors, 1.7 GB) lives in their shards 31-33 (9.7 GB, deleted after extraction)
  T="$HERE/models/.qwen-mtp-shards"
  hf download Qwen/Qwen4-35B-A3B --revision "$QWEN_REV" --include "model-0003[1-3]-of-00033.safetensors" --local-dir "$T"
  python3 tools/mtp1207.py "$T" "$MODEL_DIR" "$MTP_DIR" && rm -rf "$T"
fi
echo "ready: ./serve.sh"
