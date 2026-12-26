---
description: Author, build, test, deploy and record one Ronin engine edit end to end
argument-hint: <task> [scope: core|client:<name>] [client=internal] [bump: patch|minor]
---

You are running one Ronin engine edit in ~/ronin (the Ronin build system).
Set a lean model first if not already: /model opusplan (or /model sonnet for a simple edit).

INPUT (from the command arguments): $ARGUMENTS
Parse the task, SCOPE (core = all clients, or client:<name> = one customer only),
CLIENT to build/deploy (default: internal), and VERSION BUMP (patch or minor, default: patch).
If SCOPE or anything load-bearing is unclear, ask one short question before touching code.

Run this loop; pause only on a failed step or an ambiguous decision:

1. Orient (skip if already done this session): skim README.md, UPSTREAM, scripts/build.sh, scripts/deploy.sh.
2. Author the change as ONE isolated patch:
   - ensure .upstream exists at the pin (run: scripts/build.sh <CLIENT> once if it is missing),
   - in .upstream: git add -A && git commit -qm baseline   (existing patches become the baseline),
   - make the code edit, then: git -C .upstream diff > <PATHS>/000N-<name>.patch
     PATHS = core/patches for core scope, clients/<name>/patches for a client,
   - discard the loose edit in .upstream; the build rebuilds from the patch file.
3. Build: scripts/build.sh <CLIENT>  — every patch must apply cleanly and compile (it stops on conflict).
4. Migration check BEFORE deploy:
   docker exec pgvector psql -U postgres -d pentagidb -tAc 'select max(version_id) from goose_db_version;'
   must equal MIGRATION_LEVEL in UPSTREAM. If it does not, stop and flag it.
5. Deploy: scripts/deploy.sh <CLIENT>  — confirm container up, logs clean, and the behavior change is real.
6. Record: bump the version, add a CHANGELOG.md entry (what + why + patch file), git add -A && git commit, tag the release.
7. Keep NOTICE + UPSTREAM-LICENSE.txt; brand stays Ronin, never PentAGI.

Reversible via scripts/revert.sh (flips back to the stock base image). This is the LIVE pentest platform — do not leave it broken.
When done, commit; the caller can /clear before the next unrelated edit.
