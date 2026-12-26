# Changelog

All notable changes to this build project. Each entry records upstream pin
moves and patch/client changes so any shipped image is traceable.

## [unreleased]
### Added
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
