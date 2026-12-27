# CLAUDE.md — Ronin build system

Ronin is a **reproducible patch-overlay build system** that produces a customised,
per-client offensive-security platform on top of a pinned upstream (PentAGI CE).
Read `README.md` and `UPSTREAM` for the full model before changing anything.

```
image(client) = upstream@PIN + core/patches/* + clients/<client>/patches/* + clients/<client>/config
```

## The one rule that governs everything: patches are the source of truth

- Engine changes are **patch files**, not edits to a vendored source tree.
  - `core/patches/` — shared changes every client inherits (this is the product IP).
  - `clients/<name>/patches/` — changes for one client only.
- `.upstream/` is a **scratch working tree**, not source you own. You edit there
  only to *generate* a patch, then discard the loose edit. Never hand-edit
  `.upstream/` and leave it; the build rebuilds from patch files and the edit is lost.
- Authoring flow for any change (see `scripts/build.sh`):
  1. `scripts/build.sh <client>` once if `.upstream/` is missing (materialises it at the pin).
  2. In `.upstream`: `git add -A && git commit -qm baseline` (existing patches = baseline).
  3. Make the edit, then `git -C .upstream diff > <scope-dir>/000N-<name>.patch`.
  4. Discard the loose `.upstream` edit. The build re-applies from the patch file.
- A build **stops if any patch no longer applies** (upstream moved). Re-roll that
  patch against the new pin rather than forcing it.

## Workflow

- `/edit <task>` — one ordinary engine edit, end to end (author → build → deploy → record).
- `/feature <intake>` — port a reverse-engineered (REA) feature; same loop plus a
  clean-room reimplementation step. Intake format: `docs/FEATURE_INTAKE.md`.
- Build / deploy / revert: `scripts/build.sh`, `scripts/deploy.sh`, `scripts/revert.sh`.
- New client: `scripts/new-client.sh <name>` (scaffolds from `clients/_template/`).

## Before you deploy

- **Migration safety:** the build is schema-safe only when the live DB's goose
  level matches the pin. Check:
  `docker exec pgvector psql -U postgres -d pentagidb -tAc 'select max(version_id) from goose_db_version;'`
  must equal `MIGRATION_LEVEL` in `UPSTREAM`. If it doesn't, stop and flag it.
- This is a **live pentest platform** — never leave a deploy broken. `scripts/revert.sh`
  flips back to the stock base image.

## Reverse-engineered features (REA)

The `rea` plugin is used to find features in other software to bring into Ronin.
When porting one in:

- **Clean-room only.** Use REA evidence to understand *how a feature behaves*,
  then write **original** code that fits Ronin's patterns. Do **not** paste
  verbatim decompiled or proprietary third-party source into the repo — it carries
  copyright risk. Clean-room addresses copyright only — not patents, EULA/anti-RE terms, trade secrets, or anti-circumvention law; treat RE plus commercial reuse as a legal question and get the practice reviewed. If a request drifts toward a straight copy, flag it.
- Record provenance as a clean-room reimplementation in the CHANGELOG. Keep the specific RE target
  and your authorization record in a private, git-ignored intake file — never in committed history.
- REA is for lawful RE of software the user owns or is authorized to examine. Authorization to examine is not authorization to reproduce functionality commercially — get the practice reviewed.

## Branding & licensing

- The product brand is **Ronin**. Never reintroduce the name **PentAGI** into
  user-facing strings, labels, or output; Docker labels use `com.ronin.*`.
- Keep `NOTICE` and `UPSTREAM-LICENSE.txt`. Don't vendor the upstream tree or
  commit secrets (client config holds no secrets in git).

## Recording a change

Bump the version, add a `CHANGELOG.md` entry (what + why + patch file, plus RE
source for `/feature` work), commit, and tag the release. Commit/push only when asked.
