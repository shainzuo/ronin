# Changelog

All notable changes to this build project. Each entry records upstream pin
moves and patch/client changes so any shipped image is traceable.

## [unreleased]
### Changed
- Clean-room / RE governance hardening across the `/feature` workflow and repo
  rules. **Why:** clean-room addresses copyright only — not patents, EULA/anti-RE
  terms, trade secrets, or anti-circumvention law — and the specific RE target is
  sensitive provenance that does not belong in committed history.
  - `.claude/commands/feature.md`: adds an authorization gate (stop and flag for
    human/legal review when intake authorization is blank or the feature is a
    close port of a specific proprietary product); step-7 recording now writes a
    clean-room-reimplementation provenance note instead of the RE target.
  - `CLAUDE.md` + `docs/FEATURE_INTAKE.md`: clean-room caveated to copyright-only;
    intake captures observable behavior only (no decompiled/proprietary source,
    even in the intake); authorization must cover reimplementation, not just RE;
    specific RE target + authorization record kept in a private, git-ignored file.
  - `.gitignore`: ignore the private RE intake ledger (`docs/rea-intake/`,
    `*.intake.local.md`) and editor `*.bak` backups.

## [0.2.0] - 2026-12-27
### Added
- core/patches/0002-chunked-tool-call-writes.patch — stop large file/code
  content from ever riding in a single tool-call JSON, which truncated
  mid-emission and spun the coder/pentester through the tool-call fixer until
  `maxRetriesToCallFunction` was exhausted. **Why:** raising model/output
  budgets only moved the ceiling; a 35 KB payload still cannot be emitted in
  one call, so the cure is to never emit one.
  - `file` tool gains an `append_file` action (append to / create a file);
    schema and the coder/pentester prompts now tell agents to write a file
    larger than ~8 KB as a `write_file` first chunk + `append_file` chunks.
  - Engine chunk-guard: `write_file`/`append_file` `content` and `store_code`
    `code` over a 24 KB hard cap are refused with a soft (non-error) tool
    result telling the agent to split, so it self-corrects instead of
    invoking the fixer. `store_code` is also steered to a concise snippet.
  - Deterministic JSON repair in `providers/performer.go`: a tool-call whose
    JSON is invalid only from truncation (unterminated string, dangling
    escape, trailing comma, unclosed brackets) is repaired in-process, before
    the LLM fixer. When repair fails the original payload is handed to the
    fixer rather than a blank `{}`, and the fixer prompt now repairs truncation
    in place rather than regenerating blind. Debug logs distinguish
    deterministic-repair / tool-call-fixer fallback / chunk-guard rejection.
  - Confined to `backend/pkg/tools`, `backend/pkg/providers` and the prompt
    templates; valid in-budget tool calls behave exactly as before. Built and
    deployed as `ronin:internal` (upstream bfe9bf15, migration 20260722) on
    2026-12-27.

### Added (build/deploy tooling, since 0.1.0)
- deploy.sh: `--version <v>` and `--image <ref>` flags to deploy a pinned
  release without abusing the client arg as a tag; positional `<client>` still
  works. `--help`, `--client`, `--compose-dir` supported.
- build.sh also applies an immutable version tag from `git describe`
  (`ronin:<version>`, leading `v` stripped). Set `VERSION_TAG_SCOPE=client` for
  `ronin:<version>-<client>`. Skipped if git/describe unavailable.

## [0.1.0] - 2026-12-26
First tagged release of the **ronin** overlay-build system.
### Changed
- Docker label namespace `com.pentagi-custom.*` -> `com.ronin.*` (Dockerfile.overlay).
- Rebrand: repo/product renamed to **ronin** (GitHub shainzuo/ronin, dir ~/ronin).
- Image repo renamed `pentagi:<client>` -> `ronin:<client>` (configurable via
  IMAGE_REPO env, default `ronin`) in build.sh/deploy.sh and client env examples.
  Rebuilt & redeployed client zero as `ronin:internal` (repo a6aa01b, upstream
  bfe9bf15, migration 20260722) on 2026-12-26. Upstream base image unchanged.

### Added
- clients/internal/provider-config: agents.json (DB providers id=1 snapshot) and
  litellm.yaml (routes/fallbacks; keys are os.environ/* refs, no literal secrets).
- Project scaffold: core/ overlay build, per-client layering, build/deploy/revert/new-client scripts.
- core/patches/0001-live-provider-refresh.patch — running flows re-resolve their
  provider/model config at the start of each subtask (not only on user input).
  Touches backend/pkg/controller/{context,flow,task}.go. Compiled & deployed
  against upstream bfe9bf15 (migration 20260722) on 2026-12-26.

### Pinned
- upstream bfe9bf15 / base vxcontrol/pentagi:latest-ce / migration 20260722
