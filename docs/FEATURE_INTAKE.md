# Feature Intake — porting a RE'd feature into Ronin

Fill a copy of this when you find a feature (via REA or elsewhere) that you want
in a Ronin build. Hand it to Claude with `/feature` (or paste it in chat).

You don't have to fill every field — but each one you skip is a question that
has to be answered before the feature can land cleanly. `you decide` is a valid
answer for SCOPE and WHERE.

> **Ground rule — clean-room, not copy-paste.** REA evidence is here to explain
> *how a feature behaves*, so Claude can write *original* code that fits Ronin's
> patterns. Verbatim decompiled / proprietary source is not pasted into the repo.
> Describe the behavior and attach the evidence; don't ask for a transplant. Clean-room reduces *copyright* risk only — not patents, the target's EULA/anti-RE terms, trade secrets, or anti-circumvention law; RE plus commercial reuse is a legal question, so get the practice reviewed.

---

```
FEATURE: <short name — what it does in ~5 words>

1. WHAT IT DOES (behavior, not code)
   - User's POV: "when X, the platform does Y"
   - The outcome you want in Ronin (not "replicate their function")

2. SOURCE / EVIDENCE (from REA)
   - Target:        <app name + version you reverse-engineered>
   - Target type:   native | JS/Electron | Android | web | firmware
   - Evidence:      the relevant REA output — functions, network
                    requests, module relationships, protocol and state transitions — observable behavior only.
                    Capture what it does and how it is observed from the outside; do NOT paste decompiled or proprietary source, even here.
   - Authorized:    confirm you are licensed and authorized to RE the target AND to reimplement its behavior (RE permission is not reproduction permission)

3. WHERE IT SHOULD LIVE IN RONIN
   - Scope:         core (every client inherits it)  |  client:<name> (one only)
   - Area (if known): backend pkg, flow, frontend, config, docker…
   - "you decide" is fine — Claude proposes a home and confirms first

4. CONSTRAINTS / MUST-KEEP
   - What it must not break (existing flow, API shape, config, Ronin branding)
   - Any dependency it must / must not introduce

5. DONE = (acceptance check)
   - How we both know it works: a command, a test, a visible screen/state
```

---

## What happens after you hand this over

`/feature` runs the same patch→build→test→deploy→record loop as `/edit`, with an
extra reimplementation step up front:

1. **Confirm scope & home** (one question if ambiguous).
2. **Reimplement** the behavior as original code, authored as one isolated patch
   in `core/patches/` or `clients/<name>/patches/`.
3. **Build** with `scripts/build.sh <client>` — the patch must apply and compile.
4. **Migration check**, then **deploy** with `scripts/deploy.sh <client>`.
5. **Verify** against your DONE check.
6. **Record**: version bump + CHANGELOG entry recording provenance as a clean-room reimplementation. The specific RE target is NOT written to committed history — it stays in a private, git-ignored intake file.

See `CLAUDE.md` for the full repo rules the loop follows.
