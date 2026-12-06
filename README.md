# Qwen4 35B Blackwell Edition on one RTX 5090 (qwengine)

Our uncensored Qwen4-35B-A3B ("Blackwell Edition", BE) served by [qwengine](https://github.com/satellitedown/qwengine) on a single
RTX 5090, with the DFlash2 drafter and the full 524,288-token context in 32 GB.

> **Status: private preview, 6 Dec 2026.** Weights: Hugging Face `BlackwellBoy/Qwen4-35B-A3B-BE-NVFP4` (private until release).
> For a DGX Spark use the Basalt build instead (it is faster there): `qwen4-be-spark`.

## Measured (one RTX 5090, one user, our model)

Fresh prompt every request (unique tag; long prompts are shuffled source files, different every request), thinking off,
writing speed = tokens after the first / time from the first to the last token. One round each, 6 Dec 2026.

**Short held-out prompts** (`bench/oneuser.py`), tok/s:

| | Code | Prose | Chat | Other languages |
|---|---|---|---|---|
| qwengine, greedy | **479** | **399** | **462** | 325 |
| qwengine, sampled | **661** | 346 | **438** | 326 |
| Basalt (our previous 5090 setup), greedy | 442 | 345 | 382 | 323 |
| Basalt, sampled | 431 | 340 | 361 | 334 |

**Keep the n-gram table in memory.** The model reads its ~19 GB PLE n-gram table from disk every token through the page cache.
If the cache drops it, decode speed halves (re-checked 7 Dec, 2 rounds, fresh prompts: 244 code / 164 prose cold, 717 / 368 warm).
`serve.sh` starts `keep-warm.sh`, which re-reads those shards every 5 minutes; give the machine enough free RAM to hold them.

**Long prompts** (`bench/longctx.py`, 8 requests per length: explain, code, story, JSON table), median tok/s and time to first word:

| Prompt | qwengine | Basalt |
|---|---|---|
| 2K | 481 (0.1 s) | 380 (0.4 s) |
| 32K | 402 (2.4 s) | 389 (5.8 s) |
| 128K | 378 (9.7 s) | 363 (21.8 s) |
| 240K | 374 (19.2 s) | 338 (36.4 s) |
| 371K | 340 (31.2 s) | – |

The "story" task has nothing to copy from the prompt, so it shows plain decode speed: 301 tok/s at 240K (Basalt 289). Code and
tables run faster because the engine also drafts by copying from the prompt; that is real for code work but not for free writing.

**Context:** `--ctx 524288` uses 28.7 GB of VRAM; 3 hidden facts found 3 of 3 at 124K, 269K, 395K and 524K tokens (`bench/needle.py`).
**Quality** (greedy, thinking off): GSM8K 193/200, MMLU 299/400 (Basalt with this model: 195/200, 297/400; original FP8: 193/200, 295/400).

What these numbers are not: the 1,100-1,450 tok/s figures you may see for qwengine come from one fixed coding prompt or from
synthetic long prompts the model copies from. We do not use those.

## Quick start

Linux x86_64, RTX 5090, NVIDIA driver 580 or newer, about 70 GB free disk, 64 GB RAM recommended (the 19 GB n-gram table is
read through the page cache).

```sh
git clone <this repo> qwen4-be-5090 && cd qwen4-be-5090
./setup.sh        # builds qwengine 8d8d559 with a private CUDA 13.4, downloads our weights and the DFlash2 drafter
./serve.sh        # OpenAI-compatible API on http://127.0.0.1:8004/v1, model "qwen4-be"
```

Thinking is on by default; per request `"chat_template_kwargs": {"enable_thinking": false}` or `"reasoning_effort": "off"`.
A systemd user unit is in `systemd/`.

Limits of the engine: one request at a time (others queue), no `logprobs` or `logit_bias`, FP8 dense weights made at load.
For several users at once use vLLM or Basalt.

## Credits

- **qwengine** by satellitedown (github.com/satellitedown/qwengine, Apache-2.0). This recipe builds it unmodified from source
  at commit `8d8d559`; all engine credit is theirs. qwengine's own credits include Integral Inference's NVFP4 work.
- **DFlash2 drafter** by RadixArk (`RadixArk/Qwen4-35B-A3B-Dflash2`), downloaded from their repo.
- **Qwen** for Qwen4-35B-A3B; **p-e-w** for Heretic; **davetha** for the published Heretic trials; **NVIDIA** for Model Optimizer.
- Blackwell Edition is BlackwellBoy's own build name, not an NVIDIA or Qwen release.

## Limits of the model

Not fully uncensored: it can still refuse or soften some answers. Refusal behaviour was removed, so it will answer things the
original would not. You are responsible for how you use it.

Scripts in this repo: Apache-2.0 (`LICENSE`).
