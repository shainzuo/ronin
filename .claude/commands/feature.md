---
description: Reimplement a reverse-engineered feature cleanly into the Ronin build, end to end
argument-hint: <feature spec or path to filled docs/FEATURE_INTAKE.md> [scope: core|client:<name>] [client=internal] [bump: patch|minor]
---

You are porting ONE reverse-engineered (REA-sourced) feature into ~/ronin, the
Ronin patch-overlay build system. A feature lands as an isolated PATCH on top of
the pinned upstream — never as a direct edit to .upstream source.

INPUT (from the command arguments): $ARGUMENTS
This is a feature intake (the fields in docs/FEATURE_INTAKE.md), inline or as a
file path. Parse:
- WHAT IT DOES (the behavior to reproduce — this is the spec, not code to copy),
- SOURCE / EVIDENCE (REA output; use it to UNDERSTAND behavior, not to transplant),
- SCOPE (core = all clients, or client:<name> = one customer only),
- CLIENT to build/deploy (default: internal),
- VERSION BUMP (patch or minor, default: patch),
- DONE = the acceptance check.
If SCOPE, the home, or anything load-bearing is unclear, ask ONE short question first.

AUTHORIZATION GATE: if the intake authorization is blank, or the feature is a close port of a specific proprietary product (not a generic capability), STOP and flag it for a human/legal decision before writing any code.

CLEAN-ROOM RULE (non-negotiable): write ORIGINAL code that fits Ronin's patterns.
Do NOT paste verbatim decompiled or proprietary source from the RE target into the
repo. If the intake asks for a straight copy of third-party source, stop and flag it.

Run this loop; pause only on a failed step or an ambiguous decision:

1. Orient (skip if already done this session): skim README.md, CLAUDE.md, UPSTREAM,
   scripts/build.sh, scripts/deploy.sh, and existing patches in the target scope dir.
2. Reimplement the behavior as ONE isolated patch:
   - ensure .upstream exists at the pin (run: scripts/build.sh <CLIENT> once if missing),
   - in .upstream: git add -A && git commit -qm baseline  (existing patches become the baseline),
   - write the new code from the behavior spec (clean-room), then:
     git -C .upstream diff > <PATHS>/000N-<name>.patch
     PATHS = core/patches for core scope, clients/<name>/patches for a client,
   - discard the loose edit in .upstream; the build rebuilds from the patch file.
3. Build: scripts/build.sh <CLIENT> — the patch must apply cleanly and compile (it stops on conflict).
4. Migration check BEFORE deploy:
   docker exec pgvector psql -U postgres -d pentagidb -tAc 'select max(version_id) from goose_db_version;'
   must equal MIGRATION_LEVEL in UPSTREAM. If not, stop and flag it.
5. Deploy: scripts/deploy.sh <CLIENT> — confirm container up, logs clean, behavior change real.
6. Verify against the DONE check from the intake. Report the result honestly.
7. Record: bump the version, add a CHANGELOG.md entry (what + why + patch file +
   a clean-room-reimplementation provenance note, NOT the specific RE target — that stays in a private git-ignored intake file), git add -A && git commit, tag the release.
8. Keep NOTICE + UPSTREAM-LICENSE.txt; brand stays Ronin, never PentAGI.

Reversible via scripts/revert.sh (flips back to the stock base image). This is the
LIVE pentest platform — do not leave it broken. When done, commit; the caller can
/clear before the next unrelated feature.
