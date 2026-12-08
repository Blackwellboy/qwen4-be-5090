#!/usr/bin/env python3
"""Make a model folder that uses Qwen's updated (7 Dec 2026) MTP head with our weights.

usage: mtp1207.py QWEN_SHARDS_DIR MODEL_DIR OUT_DIR
  QWEN_SHARDS_DIR: Qwen/Qwen4-35B-A3B shards 31-33 at revision e45bb952 (the only shards holding mtp.* tensors)
  MODEL_DIR:       our BlackwellBoy/Qwen4-35B-A3B-BE-NVFP4 download
  OUT_DIR:         new folder: links to every file of MODEL_DIR, plus mtp-1207.safetensors (Qwen's 31 mtp.* tensors,
                   bytes unchanged) and an index that maps mtp.* to it. Nothing in MODEL_DIR is changed.
"""
import hashlib, json, os, struct, sys
src, model, out = (os.path.abspath(x) for x in sys.argv[1:4])
WANT = "2d56ba9c6d4148c455d7e009a637976f8e5e9610dace229d6aa934da32d11377"
os.makedirs(out, exist_ok=True)
items = []
for fn in sorted(x for x in os.listdir(src) if x.endswith(".safetensors")):
    p = os.path.join(src, fn)
    with open(p, "rb") as f:
        n = struct.unpack("<Q", f.read(8))[0]; h = json.loads(f.read(n))
    for k, v in h.items():
        if k.startswith("mtp."):
            items.append((k, v["dtype"], v["shape"], p, 8 + n + v["data_offsets"][0], v["data_offsets"][1] - v["data_offsets"][0]))
items.sort()
assert len(items) == 31, f"expected 31 mtp.* tensors, found {len(items)}"
hdr, off = {}, 0
for k, dt, sh, p, o, nb in items:
    hdr[k] = {"dtype": dt, "shape": sh, "data_offsets": [off, off + nb]}; off += nb
hdr["__metadata__"] = {"format": "pt", "source": "Qwen/Qwen4-35B-A3B mtp.* tensors, bytes unchanged"}
hb = json.dumps(hdr, separators=(",", ":")).encode(); hb += b" " * ((-len(hb)) % 8)
dst = os.path.join(out, "mtp-1207.safetensors"); s = hashlib.sha256()
with open(dst + ".part", "wb") as f:
    for b in (struct.pack("<Q", len(hb)), hb):
        f.write(b); s.update(b)
    for k, dt, sh, p, o, nb in items:
        with open(p, "rb") as g:
            g.seek(o); b = g.read(nb)
        assert len(b) == nb
        f.write(b); s.update(b)
if s.hexdigest() != WANT:
    sys.exit(f"mtp-1207.safetensors sha256 {s.hexdigest()} is not the tested {WANT} (wrong Qwen revision?)")
os.replace(dst + ".part", dst)
for fn in os.listdir(model):
    if fn != "model.safetensors.index.json" and not os.path.exists(os.path.join(out, fn)):
        os.symlink(os.path.join(model, fn), os.path.join(out, fn))
ix = json.load(open(os.path.join(model, "model.safetensors.index.json")))
n = 0
for k in ix["weight_map"]:
    if k.startswith("mtp."):
        ix["weight_map"][k] = "mtp-1207.safetensors"; n += 1
assert n == 31, f"our index maps {n} mtp.* tensors, expected 31"
json.dump(ix, open(os.path.join(out, "model.safetensors.index.json"), "w"), indent=2)
print(f"ready: {out} (mtp-1207.safetensors sha256 {WANT[:16]}..., 31 mtp.* tensors remapped)")
