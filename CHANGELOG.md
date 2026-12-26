# Changelog

All notable changes to this build project. Each entry records upstream pin
moves and patch/client changes so any shipped image is traceable.

## [unreleased]
### Added
- Project scaffold: core/ overlay build, per-client layering, build/deploy/revert/new-client scripts.
- core/patches/0001-live-provider-refresh.patch — running flows re-resolve their
  provider/model config at the start of each subtask (not only on user input).
  Touches backend/pkg/controller/{context,flow,task}.go. Compiled & deployed
  against upstream bfe9bf15 (migration 20260722) on 2026-12-26.

### Pinned
- upstream bfe9bf15 / base vxcontrol/pentagi:latest-ce / migration 20260722
