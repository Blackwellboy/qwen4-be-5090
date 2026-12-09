# Handoff for Aaron's agent

Written 9 Dec 2026, 10:47pm AEDT, when Aaron's Claude usage ran out. The master handoff (private) lives in
Blackwellboy/qwen4-dense-weight-quant, branch `findings`, HANDOFF.md. Read it first if you have access.

## What this repo is
Public RTX 5090 recipe: qwengine, BE-NVFP4 weights, Qwen's 7 Dec MTP head as the default drafter (falls behind DFlash2 past ~280K tokens), 524,288-token context in 32 GB. Text only (qwengine rejects images).

## Current state
- main `e4a12c1` (8 Dec) is current. Aaron's own 5090 runs this as a live service.
- The uncensoring edit may switch from our Heretic s6t149 edit to Spellbreaker's (benthecarman, MIT): it passed the MMLU gate, but **nothing is published until a DeepSWE coding check of it holds up** (running overnight 9-10 Dec). If it lands, this repo's packs, credits and numbers get updated.

## Open PRs
None.

## What's running
Aaron's 5090 serves this recipe live. Don't stop it without his yes.

## Next steps
1. If the Spellbreaker switch lands: NVFP4 + MTP-1207 variant of the new pack, then a 5090 restart (needs Aaron's OK).
2. An EXL3 4.5 bpw build is also planned; it needs the 5090 paused (Aaron's OK).

## Rules
- Nothing new goes public (repo changes, Hugging Face uploads, posts) without the owner's explicit yes.
- Quote measured numbers only, and say how they were measured. No refusal figures on public cards.
- No weights, secrets, private hostnames, IPs or home paths in this repo.
- Measure every change the same way: KL / top-1 against our own BF16, and one-user tok/s on held-out prompts (2+ rounds).
- Hardware: stop any job if a Spark goes over 88 °C; keep the 2,000 MHz clock cap until cooling is fixed.
