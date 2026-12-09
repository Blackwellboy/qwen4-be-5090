# Qwen4 35B Blackwell Edition on one RTX 5090 (qwengine)

> **Taking over this project?** See [HANDOFF.md](HANDOFF.md) ("Handoff for Aaron's agent").


Our uncensored Qwen4-35B-A3B ("Blackwell Edition", BE) served by [qwengine](https://github.com/satellitedown/qwengine) on a single
RTX 5090, drafting with Qwen's updated MTP head (7 Dec 2026), with the full 524,288-token context in 32 GB.

Weights: [BlackwellBoy/Qwen4-35B-A3B-BE-NVFP4](https://huggingface.co/BlackwellBoy/Qwen4-35B-A3B-BE-NVFP4) on Hugging Face.
On a DGX Spark use [qwen4-be-spark](https://github.com/Blackwellboy/qwen4-be-spark) (one user) or
[qwen4-be-spark-multi](https://github.com/Blackwellboy/qwen4-be-spark-multi) (several users) instead.

**New on 8 Dec 2026:** the default drafter is now the MTP head from Qwen's 7 Dec update of Qwen4-35B-A3B (revision
`e45bb952`, only the 31 `mtp.*` tensors changed). On our model it is **20-30% faster than the DFlash2 drafter on prose, chat and
other languages and level on code** for short prompts, and **faster or level at every prompt length we tested, up to 495K
tokens**. Greedy answers are identical with either drafter. `DRAFTER=dflash2` keeps the previous setup.

## Measured (one RTX 5090, one user, our model)

Fresh prompt every request (unique tag; long prompts are shuffled source files, different every request), thinking off,
writing speed = tokens after the first / time from the first to the last token. 8 Dec 2026, qwengine `8d8d559`.

**Short held-out prompts** (`bench/oneuser.py`, median tok/s):

| | Code | Prose | Chat | Other languages |
|---|---|---|---|---|
| **MTP (Qwen 7 Dec), greedy** | **710** | **470** | **571** | **398** |
| **MTP (Qwen 7 Dec), sampled** | **707** | **465** | **567** | **381** |
| DFlash2, greedy | 722 | 383 | 446 | 312 |
| DFlash2, sampled (3 runs, range) | 366-650 | 312-335 | 345-403 | 294-341 |

MTP greedy is 2 rounds, the others 1 round each, in the same session with the n-gram table warm. Greedy answers to 22 held-out
prompts: identical between MTP and DFlash2 (22/22).

**Long prompts** (`bench/longctx.py`, 8 requests per length: explain, code, story, JSON table; median tok/s), same session,
both drafters on the same prompt lengths:

| Prompt (tokens) | MTP | DFlash2 | MTP story | DFlash2 story | Time to first word |
|---|---|---|---|---|---|
| 1.6K | **579** | 487 | 454 | 313 | 0.1 s |
| 31K | **566** | 387 | 430 | 297 | 2.5 s |
| 124K | **550** | 305 | 407 | 272 | 10.1 s |
| 239K | **520** | 360 | 377 | 284 | 20.3 s |
| 254K | 510 | – | 320 | – | 22.0 s |
| 283K | 442 | – | 301 | – | 24.6 s |
| 322K | **432** | 373 | 309 | 238 | 28.5 s |
| 390K | 382 | 386 | 281 | 333 | 34.5 s |
| 438K | **402** | 326 | 286 | 233 | 40.1 s |
| 495K (2 requests) | 413 | 374 | – | – | 45.3 s |

**Where MTP falls off:** it holds 510-580 tok/s up to about 250K tokens, then drops by about a fifth past about 280K (to
380-440), around the end of Qwen4's native 262K window. DFlash2 is flatter, so the gap closes at long prompts: MTP was level
with DFlash2 at 390K and ahead at 322K, 438K and 495K. Time to first word is the same with both. The "story" task has nothing
to copy from the prompt, so it shows plain decode speed; code and tables run faster because the engine also drafts by
copying from the prompt.

**Context:** `--ctx 524288` uses 28.7 GB of VRAM. Three hidden facts (`bench/needle.py`) found 3 of 3 with MTP at 133K, 286K,
420K and 488K tokens, and with DFlash2 at 135K, 267K, 419K and 499K.
**Quality** (DFlash2 setup, 6 Dec; greedy output is the same with MTP): GSM8K 193/200, MMLU 299/400 (Basalt with this model:
195/200, 297/400; original FP8: 193/200, 295/400).

**Keep the n-gram table in memory.** The model reads its ~19 GB PLE n-gram table from disk every token through the page cache.
If the cache drops it, decode speed halves (re-checked 7 Dec, 2 rounds, fresh prompts: 244 code / 164 prose cold, 717 / 368 warm).
`serve.sh` starts `keep-warm.sh`, which re-reads those shards every 5 minutes; give the machine enough free RAM to hold them.
Keep the model on a local disk: read over a network share it ran at about 40% speed.

Earlier numbers (6 Dec, DFlash2 vs Basalt) are in the git history.

What these numbers are not: the 1,100-1,450 tok/s figures you may see for qwengine come from one fixed coding prompt or from
synthetic long prompts the model copies from. We do not use those.

## Quick start

Linux x86_64, RTX 5090, NVIDIA driver 580 or newer, about 70 GB free disk, 64 GB RAM recommended (the 19 GB n-gram table is
read through the page cache).

```sh
git clone https://github.com/Blackwellboy/qwen4-be-5090 && cd qwen4-be-5090
./setup.sh        # builds qwengine 8d8d559 with a private CUDA 13.4, downloads our weights and Qwen's 7 Dec MTP head
./serve.sh        # OpenAI-compatible API on http://127.0.0.1:8004/v1, model "qwen4-be"
```

Thinking is on by default; per request `"chat_template_kwargs": {"enable_thinking": false}` or `"reasoning_effort": "off"`.
A systemd user unit is in `systemd/`.

**The MTP head:** `setup.sh` downloads Qwen's shards 31-33 at revision `e45bb952` (9.7 GB, deleted afterwards), copies the
31 `mtp.*` tensors byte for byte into `mtp-1207.safetensors` (1.7 GB, SHA-256 checked) and builds
`models/Qwen4-35B-A3B-BE-NVFP4-mtp1207`: links to our files plus that file and an index that points `mtp.*` at it
(`tools/mtp1207.py`). Our download is not changed. qwengine uses the MTP head when no `--dflash-dir` is given.
**DFlash2 instead:** `DRAFTER=dflash2 ./setup.sh` and `DRAFTER=dflash2 ./serve.sh`.

Limits of the engine: one request at a time (others queue), no `logprobs` or `logit_bias`, FP8 dense weights made at load.
For several users at once use vLLM or Basalt.

## Credits

- **qwengine** by satellitedown (github.com/satellitedown/qwengine, Apache-2.0). This recipe builds it unmodified from source
  at commit `8d8d559`; all engine credit is theirs. qwengine's own credits include Integral Inference's NVFP4 work.
- **MTP head** by Qwen (Qwen/Qwen4-35B-A3B, 7 Dec 2026 update, Apache-2.0), downloaded from their repo.
- **DFlash2 drafter** by RadixArk (`RadixArk/Qwen4-35B-A3B-Dflash2`), downloaded from their repo.
- **Qwen** for Qwen4-35B-A3B and its MTP head; **p-e-w** for Heretic; **davetha** for the published Heretic trials; **NVIDIA** for Model Optimizer.
- Blackwell Edition is BlackwellBoy's own build name, not an NVIDIA or Qwen release.

Scripts in this repo: Apache-2.0 (`LICENSE`).
