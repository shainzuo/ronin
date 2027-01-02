# Changelog

All notable changes to this build project. Each entry records upstream pin
moves and patch/client changes so any shipped image is traceable.

## [0.22.9] - 2027-01-02
### Added
- **CTF client layer + reusable CTF template** (`clients/ctf/`,
  `clients/_template-ctf/`, `clients/ctf/patches/0001-ctf-template-preset.patch`).
  New per-client layer for capture-the-flag play: `client.env` (`IMAGE_TAG=ronin:ctf`,
  `AGENT_SKILLS_ENABLED=true`, CTF feature flags); a clean-room `ctf-methodology`
  skill pack (`clients/ctf/skills/ctf-methodology/SKILL.md` — rules confirmation,
  5-phase Recon→Map→Find→Prove→Flag workflow, tool routing by phase, CTF
  discipline); and a client patch adding a "Capture The Flag (CTF) Challenge"
  preset to the Templates page (`PRESET_TEMPLATES` in
  `frontend/src/pages/templates/template.tsx`, presets 11 → 12). The patch is
  copied into `clients/_template-ctf/patches/` so future CTF clients scaffolded
  from the template inherit the preset. **Why:** let CTF tasks be started from a
  ready-made flow template that carries the authorization rule (organizer-authorized
  targets only). No upstream pin change; no schema change (goose stays at pin
  `20260723`).

## [0.22.8] - 2027-01-02
### Added
- **Toolbox lazy tool shims and shared cache** (`core/docker/Dockerfile.toolbox`,
  `core/docker/toolbox/`, `core/patches/0040-toolbox-shared-cache.patch`). The 52
  shipped skills reference tools that were absent from the toolbox; rather than
  only reporting `command not found` at runtime, the toolbox now ships a PATH shim
  (`/opt/ronin/shim/<tool>` → `_dispatch`) driven by `/etc/ronin/tools.tsv` (107
  tools). On first invocation a shim locks with `flock`, installs the tool into the
  shared cache using a root-free recipe (`go`, `uv`, `uvgit`, `npm`, `npmgit`,
  `gitpy`, `gitgo`, `gitmake`, `release`, `jar`, `shell`, `alias`), then execs it;
  later invocations hit the cache directly. Installs are arch-aware inside the
  Linux container (amd64/arm64) and OS-agnostic from the host's perspective, with
  fallback roots if `/opt/ronin/cache` is unwritable. `toolbox-install` exposes the
  same manifest from the shell; 12 clean-room `gf` pattern files are seeded into
  `~/.gf` and compatibility symlinks for `LinkFinder`, `SecretFinder` and
  `GitDorker` are created under `~/tools`. Baked additions: `masscan`, `cewl`,
  `libimage-exiftool-perl`, `pandoc`, `adb`, `jadx`, `apktool`, `rustscan`,
  `nodejs`, `npm` and `libssl-dev` via apt, the static `uv`/`uvx` binary, and
  Python libraries `google-play-scraper`, `pefile`, `pyjarm`, `termcolor`, `tqdm`.
  The toolbox PATH now puts `/opt/ronin/shim`, `/opt/ronin/cache/bin`,
  `/usr/local/go/bin` and `/usr/local/bin` ahead of `/opt/venv/bin` so Go `httpx`
  no longer resolves to the Python `httpx`. Patch `0040-toolbox-shared-cache`
  mounts a shared cache in every terminal container: `<per-flow host dir>/toolcache`
  (mode 0777) when a host directory is used, otherwise the shared named volume
  `ronin-toolbox-cache`, labelled with the build's Docker labels and mounted at
  `/opt/ronin/cache`; the image creates that path owned by `pentester`, so a fresh
  named volume inherits the right ownership. `client_test.go` covers both bind
  paths. **Why:** skill steps should work on first use without a heavyweight image
  rebuild or host-specific package installation, and installed tools should persist
  across terminal containers and restarts. No schema change or migration (goose
  stays at pin `20260723`). Not included: Burp extensions, Windows/.NET-only tools,
  paid/SaaS/GUI-only products, heavy toolchains and unverifiable tool names.

## [0.22.7] - 2027-01-02
### Added
- **Agent skills — on-disk `SKILL.md` library with on-demand loading**
  (`core/patches/0039-agent-skills`, plus `scripts/build.sh`,
  `core/docker/Dockerfile.overlay` and `core/skills/`). When
  `AGENT_SKILLS_ENABLED=true`, the primary agent and pentester system prompts carry a
  compact index of the skills found under `SKILLS_DIR` (default `/opt/pentagi/skills`):
  one `- name: description (use when: <when>)` line per pack. The agent calls the new
  `load_skill` tool with an exact skill name to pull the full procedure body; the body is
  screened through the guardrails inbound filter before it is returned. A skill is a
  `SKILL.md` file with `name` / `description` / `when` front matter (name must match its
  directory and `^[a-z0-9][a-z0-9-]*$`); a new `pkg/skills` package (`Parse`, `List`,
  `Index`, `Load`) handles parsing, indexing and safe lookup. The flag defaults off, so
  when off there is no index, no tool and byte-identical prompts. `scripts/build.sh` stages
  `core/skills/` then `clients/<client>/skills/` (a client skill replaces the core one of
  the same name) into the build context and the overlay copies it to
  `/opt/pentagi/skills`. Ships with a 52-skill core library (web recon, bug-class hunts,
  OSINT, cloud/identity attack, red-team and reporting guidance), every pack carrying
  `when:` front matter. **Why:** procedure packs can be authored as plain files, keep the
  base prompt small, and are pulled in only when the agent recognises a fit. No schema
  change or migration (goose stays at pin `20260723`). Also folds two pre-existing
  test-gate drift fixes into the patch: `AGENT_MANUAL_APPROVAL` pass-through in
  `.env.example` / `docker-compose.yml`, and `RecordFindingToolName` in the prompt-variable
  validator testdata.
  - Clean-room reimplementation of the on-demand skill-loading pattern (index in prompt +
    named load tool); original Go in Ronin's tool/registry/executor conventions. The 52
    skill packs under `core/skills/` were supplied by the operator and normalized for the
    parser.

## [0.22.6] - 2027-01-02
### Added
- **Non-redirecting root `/favicon.ico`** (`core/patches/0038-root-favicon`). Browsers
  auto-probe `/<site>/favicon.ico` at the root, independent of the `<link>` tags in the
  document head. The backend's SPA static handler
  (`registerStaticFileServer`, `pkg/server/router.go`) serves any file that exists under
  the built frontend root and otherwise falls through to a `NoRoute` that `301`-redirects
  to `/` — so root `/favicon.ico` returned the HTML shell, not an icon, and a browser that
  probes the root could hold a stale/blank tab icon. Fix is frontend-only: added a
  root-level `frontend/public/favicon.ico` (a copy of the Mempō `favicon/favicon.ico` from
  v0.22.5), which Vite copies to `dist/favicon.ico`, so the static server now returns the
  real icon at `/favicon.ico` with `200` and no redirect. No backend code, schema or
  migration (goose stays at pin `20260723`); the existing `<link>`-referenced
  `/favicon/*` set is unchanged.

## [0.22.5] - 2027-01-02
### Changed
- **New Ronin logo — a kabuto / mempō samurai mask** (`core/patches/0037-ronin-kabuto-logo`),
  replacing the geometric "R" mark shipped with the v0.22.0 rebrand. Inspired by a
  user-supplied reference: flaring horns (kuwagata), a diamond forehead crest flanked by
  prongs, and a double-chevron mempō "fang" mouth — symmetric and angular, drawn as a
  stroke mark in `currentColor` so it inherits the Crimson Edge vermilion (palette
  unchanged from v0.22.0). `logo.tsx` carries the mark; the full favicon / PWA set
  (`favicon.svg`, `favicon.ico` at 16/32/48, `favicon-96x96.png`, `apple-touch-icon.png`,
  `web-app-manifest-{192,512}.png`) was regenerated to match; `site.webmanifest` unchanged.
  Frontend-only; no backend, schema or migration (goose stays at pin `20260723`). Verified:
  `tsc -b` clean, `vite build` OK, the full patch stack `0001`–`0037` applies cleanly, and
  the mark renders correctly on the dark login panel. Renumbered from a working `0036` to
  `0037` to sit above the `0036-test-gate-findings-mcp-drift` patch that shipped in v0.22.3.

## [0.22.4] - 2027-01-02
### Changed
- **Deploy no longer prints the compose orphan-container warning** (scripts/deploy.sh).
  `deploy.sh` loads only the base `docker-compose.yml`, so any service from an overlay
  compose file (`docker-compose-mcp.yml`, observability, ...) that is running looks like
  an orphan to compose and triggers a `Found orphan containers` warning on every deploy.
  Prefixed the `docker compose up` with `COMPOSE_IGNORE_ORPHANS=true` to silence it.
  Deliberately **not** `--remove-orphans`, which would tear those overlay services down on
  every deploy — the suppression is non-destructive and leaves MCP/observability containers
  running. Build-system script only (deploy.sh is not in the image); no overlay patch,
  backend, schema or migration; no rebuild needed.

## [0.22.3] - 2027-01-01
### Fixed
- **Frontend test/gate drift from Ronin feature patches reconciled** (patch
  `0036-test-gate-findings-mcp-drift`). Seventeen vitest failures, all pre-existing and
  unrelated to the v0.22.0 rebrand, traced to two Ronin features whose patches touched
  production code but left the upstream gates and fixtures stale. Production was already
  correct in every case; only the tests needed to catch up:
  - **`findings` collection** (from patch `0023-flow-findings`): added to `listOrder`,
    `queryKeyArgs` and `APPEND_ONLY_LIST_FIELDS` in production, but its source-of-truth
    gates and the flow-query mocks did not know about it. Registered `findings` →
    `GetFlowFindings` (created_at ASC → chronological) in the list-order gate's `servedBy`
    map, added `findings` to the two `apollo.test.ts` query-key gate expectations, and
    added `findings: []` to the flow-query payloads in `flow.test.tsx`,
    `flow-provider.catch-up.test.tsx` and `user-provider.test.tsx` (the missing field made
    Apollo return a partial cache result).
  - **`/settings/mcp` route** (from patch `0004-mcp-frontend`): a real app route not yet in
    the e2e sweep manifest. Added to the `route-manifest` gate's `EXCLUDED` list with a
    reason, matching the `/settings/account` precedent (needs a cassette + visual baseline
    before joining the sweep).
  - **`useSystemSettings` in `flow.tsx`** (from patch `0020-manual-approval-hitl`): once the
    `findings` fix let `flow.test.tsx` render further, the Flow page hit `useSystemSettings`
    with no `SystemSettingsProvider` in the render harness. Mocked the provider the same way
    the test already mocks its siblings (`providers-provider`, `favorites-provider`).

  Frontend test-only; no overlay production code, backend, schema or migration. Full vitest
  suite green under the pinned Node (24.17.0): 138 files, 2804 passed, 0 failed.

## [0.22.2] - 2027-01-01
### Fixed
- **Toolbox sandbox image: writable `/work` and retry-friendly Go module fetch**
  (core/docker/Dockerfile.toolbox). Records a pre-existing working-tree fix to the
  `ronin-toolbox` image: (1) create `/work` (the agent's working dir, which the server
  creates as root) owned by the `pentester` runtime user, so tool output like
  `nmap -oX /work/out.xml` no longer fails with `EACCES`; (2) set `GOFLAGS`/`GOPROXY`/
  `GOSUMDB` so the many per-tool module downloads survive transient proxy blips instead
  of failing the build. Build-system only (the separately-built toolbox image); no
  overlay patch, backend, schema or migration. Committing it clears the `-dirty`
  suffix on the `ronin:<version>` image tag (`git describe --dirty`).

## [0.22.1] - 2027-01-01
### Changed
- **Image OCI labels de-branded** (core/docker/Dockerfile.overlay, scripts/build.sh).
  The overlay inherited the CE base image's `org.opencontainers.image.*` labels, which
  still advertised PentAGI (`title=pentagi`, `authors=PentAGI Development Team`,
  `source`/`url` → the upstream GitHub, `version=2.3.0-ce`). The final stage now
  overrides them to Ronin: `title`/`vendor`/`authors=Ronin`, a Ronin description,
  `version`/`revision`/`created` from the build (new `VERSION` build-arg passed by
  `build.sh`), and empty `source`/`url`/`documentation` (no Ronin URL to point at).
  **`com.pentagi.version` is deliberately left in place** — the update server reads the
  installation's edition from it (`check-version-label.sh`). Build-system only; no
  patch, backend, schema or migration (goose == pin 20260723). Verified: image rebuilt
  and `docker inspect` shows no PentAGI in any label; redeployed `ronin:internal`.

## [0.22.0] - 2027-01-01
### Changed
- **Full frontend rebrand to Ronin, with a new "Crimson Edge" visual identity**
  (core/patches/0035-ronin-branding.patch). **Why:** the UI still shipped upstream's
  PentAGI name, blue palette and logo; the product is Ronin and the whole front end
  should say so. One core patch, frontend-only.
  - **Every user-facing string is now Ronin.** The document-title system
    (`APP_NAME` in `render-title.tsx`, which drives `"<page> — Ronin"` everywhere),
    the browser `<title>`, the login wordmark, the sidebar brand, the version panel
    ("Ronin is up to date", update copy, version row), the flow composer placeholders
    ("Describe what you would like Ronin to test…"), the automation status messages
    ("Ronin is working…"), the resources upload hint and the API-tokens empty state.
  - **Crimson Edge palette.** The blue hue (oklch hue 245) is replaced by Japanese
    vermilion (hue ~30) across both themes — `--primary`/`--ring`/`--accent`,
    sidebar, the chart ramp (now a warm vermilion→amber→gold spread), and the editor
    `--link`/`--editor-accent`. Dark mode moves to a warm near-black canvas with a
    bone-white foreground; light mode to a warm near-white. `--destructive` is pushed
    to a cooler alert-red (hue 18) so it stays distinct from the vermilion brand.
    Text colors keep their lightness/chroma envelope so AA contrast is preserved; the
    hue-diverse code-syntax tokens are left as tuned upstream.
  - **New Ronin "R" mark.** `components/icons/logo.tsx` is a clean geometric stroke
    "R" (inherits `currentColor`, so it themes in the sidebar). A full favicon/PWA
    set is regenerated from it: `favicon.svg`, `favicon.ico` (16/32/48), `favicon-96x96`,
    `apple-touch-icon` (180), maskable manifest icons (192/512), and `site.webmanifest`
    (name → Ronin, `theme_color` vermilion, `background_color` near-black).
  - **Internal identifiers** renamed for consistency: the frontend package name, the
    `chunk-reload` localStorage namespace (`ronin:chunk-reload-at`), the apollo-title
    symbol (`ronin.apolloTitle`), and the releases-URL constant (`RONIN_RELEASES_URL`).
  - **Deliberately left untouched** because they are infrastructure, not branding, and
    changing them would break the build/updater/e2e: the updater source URL value
    (`github.com/vxcontrol/pentagi/releases`), the `/opt/pentagi` deploy paths, the
    `PENTAGI_*` env var names, the `pentagi-terminal-*`/`pentagi-db`/`pentagi-e2e`
    docker names, and the `@pentagi.com` e2e fixture accounts.
  - **External release links removed.** The version panel's "All releases" row and
    per-version release-notes link (the only remaining links to upstream's GitHub)
    are gone, along with the now-dead `RONIN_RELEASES_URL`/`releaseNotesUrl`/
    `ExternalLinkRow` helpers. The in-app update-status badge and the "Maintenance →
    Update Ronin" installer instruction stay — update detection is backend-driven
    (`useVersionInfo()`), so it is unaffected. No PentAGI URL remains in the UI.
  - Tests updated to match: `document-title`, `version-panel`, `main-sidebar` units and
    six e2e specs. **No backend, schema or migration** — goose stays == pin 20260723.
    Verified: `tsc -b` clean; targeted vitest green (56/56); full production `vite build`
    succeeds; the whole patch stack 0001–0035 applies cleanly via `git apply --check`;
    login confirmed in light and dark from the served bundle.

## [0.21.2] - 2027-01-01
### Added
- **Subagents rail — recent-handoff strip, header counts, a11y, and an idle
  label** (core/patches/0034-subagents-rail-recent-counts-a11y.patch, extends
  0033). Four frontend-only refinements completing the rail enhancement set:
  - **Recent-handoff strip:** a compact `Recent` row of the last 5 delegations'
    executor icons (each a button that filters the log to that agent) — the flow's
    recent rhythm at a glance, beside the per-task "last agent" rows from 0033.
  - **Header counts:** alongside `done/total tasks`, the header now shows
    `done/total subtasks` across the active task(s) and a total `N handoffs`
    count — all derived from `tasks`/`agentLogs` already in hand.
  - **Accessibility + polish:** the collapse toggle carries `aria-expanded` and an
    `aria-label`; the elapsed clock is an `aria-live="polite"` region; truncated
    task/subtask titles get a `title` tooltip so the full text is readable; and the
    collapsed/expanded state now **persists** across remounts via `localStorage`
    (`ronin.subagents-rail.collapsed`, guarded for sandboxed/private mode).
  - **Idle-but-running label:** when the flow is `running` but no task is actually
    `running` (all `waiting`), the header shows an italic `waiting to schedule` so
    the waiting fallback is not misread as active work.
  - Frontend only (1 file), same data sources — **no new query, no backend, no
    schema, no migration** (goose stays == pin 20260723). Verified: `tsc -b` +
    eslint (`--max-warnings 0`) + prettier clean; built + deployed `ronin:internal`;
    the `waiting to schedule` / `handoffs` / `subtasks` / `Recent` markers are
    present in the served flow bundle.

## [0.21.1] - 2027-01-01
### Added
- **Subagents rail — per-task last agent, and the failure pill is now clickable**
  (core/patches/0033-subagents-rail-per-task-agent.patch, extends 0032). **Why:**
  after v0.21.0 showed multiple running tasks in parallel, the rail still showed
  only one global "most recent delegation" at the bottom (you could not tell which
  agent was working which task), and the `⚠ N failed` count was inert text.
  - **Per-task last agent:** each shown task now renders its own most-recent
    delegation (`initiator → executor`) inline beneath it — the latest completed
    agent log whose `taskId` is the task or whose `subtaskId` belongs to it. The
    single global delegation row remains only as a fallback when no task is
    active (e.g. a finished flow), so that view is unchanged.
  - **Clickable failure pill:** the header pill is now a button that filters the
    Agents log to the failed tasks (`onSelectFailedTasks` → the parent's existing
    `form.setValue('filter', { taskIds })`). To allow a nested interactive control
    the header was split from one big toggle button into a flex row: a toggle
    button (chevron + status + task count) plus the pill button plus the clock —
    avoids a button-inside-a-button.
  - Frontend only (2 files), same data sources — **no new query, no backend, no
    schema, no migration** (goose stays == pin 20260723). Verified: `tsc -b` +
    eslint (`--max-warnings 0`) + prettier clean on the changed files; built +
    deployed `ronin:internal`; the pill's `Filter to failed tasks` marker is
    present in the served flow bundle.

## [0.21.0] - 2027-01-01
### Added
- **Subagents rail upgraded — parallel activity, click-through filtering, and a
  failure pill** (core/patches/0032-subagents-rail-parallel-filter.patch, extends
  0027). **Why:** the v0.19.0 rail collapsed a multi-agent flow to a single active
  task/subtask, hid failures, and was read-only — an operator could not see
  concurrent work, could not tell at a glance that a task had failed, and could not
  jump from the rail into the matching delegation log.
  - **Parallelism:** the rail now lists **all** currently-running tasks (and each
    one's running subtasks), not just the first; when nothing is running it still
    shows the single next-waiting item as before. The list caps at 4 tasks / 3
    subtasks-per-task with a `+N more` overflow so the header stays compact.
  - **Click-through to filter:** the active-task rows and the recent delegation's
    executor chip are now buttons. Clicking a task sets the Agents-tab task filter
    to that task; clicking the executor sets the search box to that agent — both
    reuse the existing filter form (the rail calls back into the parent's
    `form.setValue`, no new filtering logic).
  - **Failure pill:** a red `⚠ N failed` count appears in the header whenever any
    task status is `Failed`, so trouble is visible without opening the log.
  - Frontend only (2 files), reuses `flowData.tasks`/`agentLogs`/`flowStatus` from
    the flow provider — **no new query, no backend, no schema, no migration** (goose
    stays == pin 20260723). Clean-room generic UI; no CSI/CAI assets or source.
    Verified: `tsc -b` + eslint (`--max-warnings 0`) + prettier clean on the changed
    files; built + deployed `ronin:internal`; the new `" failed"` and `" more"`
    literals are present in the served flow bundle alongside the rail.

## [0.20.3] - 2027-01-01
### Added
- **Findings are now actionable — send any finding to the assistant.** Each finding
  card in the Findings tab gains a **Send to assistant** button and a **Quick task**
  preset menu (Enumerate this host / Run a full test / Investigate further)
  (core/patches/0031-findings-to-assistant.patch). **Why:** the operator needs to
  pivot from a discovered host, service or vulnerability into a focused
  investigation without leaving the mother flow or standing up a new flow — the
  flow's own assistant already shares its sandbox containers, provider settings and
  findings register, so anything the assistant confirms lands back in the same tab.
  - Seeds the assistant composer with the finding's context (category, target,
    title, severity, description, evidence); a preset prepends a task line. It
    **populates and waits** — nothing is sent until the operator reviews and submits
    (the card says so). In-progress composer text is preserved (appended, not
    overwritten).
  - Mechanism: a shared `assistantSeed` (nonce + text) on the flow provider; the
    shared `FlowForm` gains an `injectedMessage` prop that mirrors its existing
    template-injection path and focuses the input. On mobile the Assistant tab is
    brought forward (nonce-guarded to fire once per send); on desktop the assistant
    is an always-visible panel, so no tab switch is needed.
  - Frontend only (5 files), **no schema, no migration** (goose stays == pin
    20260723). Verified: typecheck + eslint (`--max-warnings 0`) + prettier clean on
    the changed files; built + deployed `ronin:internal`; the feature's strings are
    present in the served bundle.

## [0.20.2] - 2027-01-01
### Changed
- Findings register now captures the **attack surface**, not just vulnerabilities:
  the pentester and primary-agent prompts are told that after any host, domain or
  subdomain enumeration step they must record every newly discovered in-scope host
  before moving on — each in-scope apex/host/IP/URL as a `target`, and each
  subdomain/port/service/technology as `attack_surface` — one `record_finding`
  call per host, keyed by its `target` string so repeats are not recorded twice
  (core/patches/0030-findings-host-capture.patch). **Why:** the register already
  supported `target`/`attack_surface` categories and the prompts already named
  "subdomain", but when a recon command dumps many hosts at once the model tended
  to summarise them in prose instead of emitting a `record_finding` per host, so
  the Findings tab showed vulnerabilities but not the discovered hosts the operator
  needs as the engagement's host inventory. Prompt-only (two `.tmpl` files); no
  logic, schema, or migration change (goose stays == pin 20260723). Capture is
  best-effort by construction — a prompt rule raises coverage but does not
  guarantee every host; deterministic extraction from recon tool output is a
  possible follow-up if the prompt proves leaky. Verified: patch applies clean;
  built + deployed `ronin:internal`; both rule strings present in the live binary.

## [0.20.1] - 2026-12-31
### Changed
- Guided Pentest wizard: the capabilities step now carries a one-line hint that
  the list is **descriptive** — it tells the agents what to use — and that the
  real enable/disable control is **Settings → MCP Servers**
  (core/patches/0029-wizard-mcp-hint.patch). **Why:** the MCP checkboxes compose
  the brief text only; actual tool availability comes from the global, file-backed
  MCP manager injected into every agent executor, independent of the wizard, so
  the UI should not imply that unticking a server here disables it. Copy-only
  change; no logic, backend, schema, or migration change (goose stays == pin
  20260723). Verified: typecheck + eslint + prettier clean; built + deployed
  `ronin:internal`; the hint string is present in the served bundle.

## [0.20.0] - 2026-12-31
### Added
- **Guided Pentest wizard** — a scoped, consented, runtime-aware front door to
  starting an automation flow (core/patches/0028-guided-pentest-wizard.patch).
  **Why:** a new flow was a single free-text box; there was no prompt to state
  scope, rules of engagement, or an authorization attestation, and nothing told
  the operator which capabilities this install actually has.
  - Frontend only. A new `features/flows/guided-pentest-wizard.tsx` (a 4-step
    dialog) reached from a **Guided setup** button on the new-flow page
    (automation flows only): (1) objective + in-scope / out-of-scope targets,
    (2) rules of engagement (preset constraints + free-text), (3) capabilities,
    (4) authorization. On finish it composes a structured Markdown engagement
    brief and prefills the flow's message box (the form is remounted via a key);
    the operator reviews and submits normally.
  - **Consent lives in the flow's first task** — the attestation and scope are
    written into the composed brief, which becomes the flow's opening message.
    No new table, **no schema change, no migration** (goose stays == pin
    20260723).
  - **Runtime-aware ("device-aware")** — the capabilities step lists the
    always-present sandbox tools plus the MCP servers this install has
    configured (read from the existing `mcpServers` query), each with its live
    connection status; servers that are not connected are shown disabled. No new
    query or backend change.
  - **Honest boundary, not enforcement** — the authorization step records an
    operator attestation (name + required confirmation) and the scope is written
    into the brief as a boundary the agents are told to respect. It is a recorded
    attestation, **not an access control**; blocking out-of-scope targets at the
    tool layer (hanging off the same executor checkpoint as guardrails 0006 /
    cost cap 0008) is a deliberate heavier follow-up, not in this patch.
  - Clean-room generic UI pattern (a scoped-engagement setup wizard); no CSI/CAI
    assets, branding, or source.
  - Verified: frontend typecheck + eslint + prettier clean; built + deployed
    `ronin:internal`; the wizard's marker strings are present in the served
    bundle.

## [0.19.0] - 2026-12-31
### Added
- **Subagents rail** — a live activity rail at the top of the flow's **Agents**
  tab that makes the multi-agent work visible at a glance
  (core/patches/0027-subagents-rail.patch). **Why:** the Agents tab was a flat,
  searchable log of completed delegations, so an operator could not tell at a
  glance what the flow is doing *now* — which task and subtask are active and
  which specialist acted last.
  - Frontend only. A new `features/flows/agents/flow-agents-rail.tsx`, mounted in
    the Agents panel's sticky header above the search box, renders: the flow
    status (reusing `flow-task-status-icon`), a `done/total` task count, a live
    "since last agent activity" elapsed clock (ticks every 1s only while the flow
    is `running`), and the active chain — the running-or-waiting task, its
    running-or-waiting subtask, and the most recent agent delegation
    (`initiator → executor`, reusing `flow-agent-icon`). Collapsible.
  - Reuses data the flow already loads (`flowData.tasks`, `agentLogs`,
    `flowStatus` from the flow provider) — **no new query, no backend change, no
    schema change, no migration** (goose stays == pin 20260723). Clean-room
    generic UI pattern (an activity/status rail); no CSI/CAI assets, branding, or
    source.
  - Honest semantics: an agent log is written when a delegation *completes*, so
    the rail labels the agent row as the most recent activity and derives live
    status from the authoritative task/subtask `status`, not from the log.
  - Verified: frontend typecheck + eslint + prettier clean; built + deployed
    `ronin:internal`; the rail's marker string is present in the served bundle.

## [0.18.1] - 2026-12-30
### Fixed
- A `stop reason 'length'` with no usable content or tool call no longer spins
  the agent chain through three identical retries and the reflector recursion
  guard. **Why:** the common cause is a single tool call carrying too much
  content (a ~42 KB `write_file` payload cut off mid-JSON) — retrying the
  identical request truncates the same way every time (flow 7, subtask 278).
  Raising `max_tokens` only moves the ceiling (the v0.2.0 lesson).
  - core/patches/0026-truncation-retry-feedback.patch: the "no content and tool
    calls in response: stop reason 'length'" error is wrapped in a new
    `errResponseTruncated` sentinel; when the retry loop sees it, it appends a
    human turn telling the model the response was cut off and to split the write
    into chunks (`write_file` first ~8 KB, then `append_file` ~8 KB per call,
    never > 24 KB per call) before the next attempt.
  - core/patches/0025-primary-agent-chunked-writes.patch: the chunked-write
    guidance previously existed only in the coder/pentester prompts; the
    primary_agent prompt (the agent that actually attempted the oversized write
    in flow 7) now carries the same `<large_files>` guidance, with `FileToolName`
    added to its prompt data map and `PromptVariables` allow-list.
  - No migration, no schema change. Verified: backend builds; `pkg/providers` and
    `pkg/templates` tests green (the `templates/validator` `RecordFindingToolName`
    failure is pre-existing — it fails identically on the baseline without these
    patches); both patches apply cleanly to the pinned upstream.

## [0.17.1] - 2026-12-29
### Fixed
- Agents are now actually prompted to use `record_finding`, and the Settings →
  Prompts page reflects it (core/patches/0024-findings-prompt-protocol.patch).
  **Why:** v0.17.0 gave the pentester/primary/assistant executors the
  `record_finding` tool and a tool description, but no prompt told the agent to
  call it — so the Findings tab would have stayed empty in practice.
  - Added a `## FINDINGS REGISTER` protocol section to the pentester,
    primary_agent and assistant prompt templates: when to call the tool (target /
    attack_surface / vulnerability / note), to reuse the same `target` string so
    findings group by target, to record as soon as confirmed, and not to record
    speculation as a vulnerability.
  - The section references the tool via the `{{.RecordFindingToolName}}`
    placeholder (added to the prompt data maps + allowed-variable lists), so it
    stays in sync with the tool name. The Settings → Prompts page shows the
    default templates, so the new section appears there automatically.
  - No migration, no schema change. Verified: backend builds; template render
    test confirms all three prompts carry the section + placeholder; built +
    deployed `ronin:internal`; the live binary contains the section.

## [0.17.0] - 2026-12-29
### Added
- **Findings register** — a new **Findings** tab in the flow view (right after
  Screenshots) that documents the engagement's discoveries as the run progresses,
  grouped by category and by target (core/patches/0023-flow-findings.patch).
  **Why:** while a flow or assistant task runs, the agents find many targets,
  attack surfaces and vulnerabilities, but that material only existed as prose in
  tool output — there was no single, organized place to see it.
  - Backend: new `flow_findings` table (migration `20260723`) with
    `category` (target / attack_surface / vulnerability / note), `title`,
    `target`, optional `severity` (info/low/medium/high/critical), `description`,
    `evidence`, `status` (open/confirmed/false_positive/fixed), and task/subtask
    links. New `findings(flowId)` query + `findingAdded(flowId)` subscription,
    with `findings.view` / `findings.subscribe` privileges seeded for both roles.
  - New `record_finding` agent tool (pentester + primary executors) so the agent
    writes structured findings as it confirms them; findings are published live
    to the tab via the subscription.
  - Frontend: Findings tab groups by category → target, with severity/status
    badges, collapsible description + evidence, and a search box. Findings are
    appended live (Apollo cache config + chronological list order).
  - No upstream pin move; migration level bumped to `20260723`. Verified:
    typecheck + lint + prettier clean; built + deployed `ronin:internal`; goose at
    `20260723`, `flow_findings` table present, privileges seeded, `record_finding`
    in the binary, findings code in the bundle, container healthy.

## [0.16.1] - 2026-12-29
### Fixed
- The generation status pill now **floats** at the bottom of the assistant
  transcript instead of scrolling away with the message list
  (core/patches/0022-floating-generation-status-pill.patch). Moved it out of the
  scrolling container into a `pointer-events-none absolute inset-x-0 bottom-4`
  wrapper (centred, `pointer-events-auto` on the pill itself, `shadow-md`), so it
  stays visible while you scroll the assistant page. Renders nothing when idle
  (the component returns null). Frontend-only, one file
  (`flow-assistant-messages.tsx`). Verified: typecheck, lint, prettier clean; 239
  tests pass; built + deployed `ronin:internal`; live bundle carries the floating
  wrapper; container healthy.

## [0.16.0] - 2026-12-29
### Added
- **Settings toggle for manual approval (HITL)** — a per-user switch in Settings →
  Account to turn manual approval on/off without touching the env
  (core/patches/0021-manual-approval-settings-toggle.patch). The flag is persisted
  in the user's existing preferences blob (`user_preferences.manualApproval`, no
  migration — goose stays at pin 20260722) and pushed to other tabs via the
  existing `settingsUserUpdated` subscription.
  - Backend: `approval.Broker.EnabledFor(userID)` — global `AGENT_MANUAL_APPROVAL`
    OR the user's own toggle; the executor passes the flow's userID. New
    `SetManualApproval` sqlc query (hand-written generated code — sqlc not
    installed), `setManualApproval(manualApproval)` mutation, `manualApproval` on
    the `UserPreferences` type. gqlgen + frontend codegen regenerated; e2e cassette
    updated.
  - Frontend: `useManualApproval` hook (reads `settingsUser`, subscribes to
    updates, calls the mutation) + a "Manual approval" Switch card on the Settings
    → Account page.
  - Verified: `go build ./...`, `pkg/approval` (10 tests) + `pkg/controller` pass;
    frontend typecheck, lint, prettier clean, 239 tests pass; built + deployed
    `ronin:internal`; live bundle + binary carry `setManualApproval`; container
    healthy.

## [0.15.0] - 2026-12-29
### Added
- **Manual approval (HITL) for external tool calls** — the Automatic/Manual
  autonomy toggle (core/patches/0020-manual-approval-hitl.patch). New
  `AGENT_MANUAL_APPROVAL` env flag (bool, default off): when on, an
  external-boundary tool call (MCP, web/search — the same boundary the guardrails
  screen) pauses before it runs and waits for an operator to approve it from the
  flow UI. Off keeps an automatic run byte-identical to today.
  - Backend: new `pkg/approval` broker (process-global, like `guardrails.Default()`)
    — `Request` blocks on a decision channel, `Resolve` delivers the operator's
    answer, `CancelFlow` unblocks on Stop. Wired into the executor at the same
    checkpoint as the guardrail (before `wrapHandler`); a denied call returns a
    "denied by the operator" notice to the agent, a stopped flow returns
    `ErrStopped`. `StopFlow` cancels pending approvals so a Stop never wedges.
  - GraphQL: `pendingApprovals(flowId)` query + `resolveApproval(flowId, requestId,
    approved)` mutation, `PendingApproval` type, and `agentManualApproval` on the
    existing `Settings` type (read by the UI via `useSystemSettings()`). gqlgen +
    frontend codegen regenerated; e2e cassette updated with the new required field.
  - Frontend: `FlowApprovalCard` in the automation message stream (polls pending
    approvals, Approve/Deny per request) + a "Manual approval" badge in the flow
    header when the flag is on. Also made `isGuardrailLog` null-safe (a pre-existing
    0007 test-fixture crash on a log without `message`).
  - No DB migration (goose stays at pin 20260722). Verified: `go build ./...`,
    `pkg/approval` tests (7) + `pkg/controller` pass; frontend typecheck, lint,
    prettier clean, 75 flow tests pass; built + deployed `ronin:internal`; live
    bundle + binary carry `pendingApprovals`; container healthy.

## [0.14.1] - 2026-12-29
### Fixed
- The generation status clock no longer shows a multi-day elapsed time. It
  anchored on the *earliest* log of the assistant's whole history, but an
  assistant is long-lived — its log stream accumulates every turn (a 3-day-old
  assistant held logs from 3 days ago), so an active run could read e.g. `86h
  7m`. The clock now anchors on the start of the **current run**: the most
  recent `input` log (the user's message for this turn), and the tooltip's
  per-stage breakdown is scoped to that run's logs only. When no input log
  exists yet the elapsed time is unknown rather than counted from history.
  (core/patches/0019-generation-elapsed-run-anchor.patch.) Frontend-only, two
  files (`generation-status.ts`, `generation-status.test.ts`). Added a
  regression test for a multi-day-history assistant (Dec 26 → Dec 29) and for
  scoping stage timings to the current run. Verified: typecheck + lint + prettier
  clean; 30 tests pass; built + deployed `ronin:internal`; container healthy.

## [0.14.0] - 2026-12-29
### Added
- Staged generation status pills with an elapsed timer on the Assistant message
  stream (core/patches/0018-generation-status-pills.patch). While an assistant is
  working, a live one-line pill sits at the bottom of its log stream showing an
  animated activity dot, the current stage label (**Preparing the request…**,
  **Thinking**, **Working**, **Writing the response**) and an elapsed-time
  counter ticking every 500ms; a tooltip breaks the elapsed time down by stage
  (thinking / working / writing). The stage is derived from the assistant's own
  log stream (`MessageLogType`), so it works on the existing log feed with no
  backend, GraphQL, schema or DB change (goose stays at pin 20260722). Frontend-
  only: new `generation-status.ts` (stage derivation + stage timing helpers),
  `flow-generation-status.tsx` (the pill) and a unit test, plus a 5-line hook
  into `flow-assistant-messages.tsx`. The component owns its own clock so the
  transcript does not re-render per tick. Verified: typecheck, lint and prettier
  clean; 11 new tests (28 in the messages suite) pass; built + deployed
  `ronin:internal` (upstream bfe9bf15); the live bundle carries
  `generation-elapsed`; container healthy.

## [0.13.1] - 2026-12-29
### Fixed
- The sidebar no longer runs behind the usage status bar. The desktop sidebar is
  a `fixed` element anchored to the viewport (`inset-y-0 h-svh`), so once the bar
  (v0.10.0, `h-7`) was added it overlapped the sidebar's bottom row — the
  `admin@pentagi.com` email and the collapse/settings buttons were covered. Sized
  the sidebar to the shell height instead (`top-0 h-[var(--app-shell-h,100svh)]`,
  which already subtracts the bar), so the sidebar footer sits above the bar.
  (core/patches/0017-sidebar-status-bar-height.patch.) Frontend-only, one class
  change + comment. Verified: typecheck + lint + prettier clean; built + deployed
  `ronin:internal` (upstream bfe9bf15), the sidebar chunk carries the new class,
  the CSS rule `height:var(--app-shell-h,100svh)` is generated, no full-viewport
  `fixed inset-y-0 … height:100svh` sidebar rule remains, container healthy.

## [0.13.0] - 2026-12-29
### Added
- Cost-ceiling warning on the usage status bar: the **Current session** cost now
  turns **amber at ≥80%** and **red at ≥100%** of the per-flow
  `AGENT_COST_LIMIT_USD` ceiling (core/patches/0015-amber-cost-cap.patch), with a
  tooltip line showing `Ceiling: $Y (NN%)`. When no cap is set
  (`AGENT_COST_LIMIT_USD=0`, the default) the bar is byte-for-byte v0.10.0
  behavior. **Why:** v0.8.0 added the hard cost ceiling and v0.10.0 added the live
  cost meter, but the two were disconnected — an operator had no visual warning as
  a flow approached its budget. This closes the loop: meter → warning → cap.
  - Backend exposes the ceiling to the UI: a single `agentCostLimitUsd: Float!`
    field on the GraphQL `Settings` type, resolved from the existing
    `Config.AgentCostLimitUSD` (no new query — the frontend already reads
    `settings`). gqlgen regenerated; swag not needed (the REST swagger does not
    embed the GraphQL model). No new config, no backend behavior change.
  - Frontend `usage-status-bar.tsx` reads the limit via the existing
    `useSystemSettings()` context and colors the session cost by ratio; the Global
    group stays uncolored (the ceiling is per-flow). Palette matches the guardrail
    cards (`text-amber-600` / `text-destructive`). e2e settings cassette updated
    for the new required field.
  - Generic UI/threshold capability, no RE provenance (not a reverse-engineered
    port). No DB migration — goose stays at the pin (20260722). Verified:
    typecheck + lint + prettier clean; built + deployed `ronin:internal` (upstream
    bfe9bf15), the backend binary embeds the field and the bundle carries the amber
    logic, container healthy.

## [0.12.0] - 2026-12-29
### Added
- Portable, cross-OS MCP companion servers for the web-hacking tooling
  (core/patches/0016-mcp-companions.patch + repo `mcp/`). **Why:** the earlier
  reboot-persistence for the Playwright/Burp bridges was a macOS-only launchd
  setup with a Node path pinned to one nvm version — it would break on Linux or
  Windows installs and on any Node change. This replaces it with a mechanism
  that is identical on every OS Docker supports and carries no host Node/nvm
  dependency.
  - New `docker-compose-mcp.yml` overlay (shipped in the upstream tree via the
    patch) runs **Playwright MCP** as a `restart: unless-stopped` service on the
    stack's `pentagi-network`; the image carries its own Node + browsers.
    `docker compose -f docker-compose.yml -f docker-compose-mcp.yml up -d`.
    Reboot persistence comes from the restart policy (Docker starts it on boot).
    pentagi reaches it container-to-container at `http://playwright-mcp:8931/mcp`
    (private address → needs `MCP_ALLOW_PRIVATE_EGRESS=true`). The file also
    carries a commented Linux `burp-bridge` service (`network_mode: host`).
  - `mcp/` (repo): operator runbook (`mcp/README.md`) and the host-side Burp
    bridge for macOS/Windows (`mcp/host-bridge/burp-bridge.sh` — locates any
    installed Node generically, no pinned nvm version; plus a launchd template).
    Burp is the one companion that must stay host-pinned on Mac/Win because its
    MCP server is localhost-only.
  - **Fixed the preset URLs** in Settings → MCP Servers (settings-mcp.tsx): the
    Burp preset pointed at Burp's own port (9876) instead of the bridge (9879),
    and Playwright now points at the `playwright-mcp` Compose service; preset
    notes updated to match. Frontend compiles; no backend/schema/DB change —
    goose stays at the pin (20260722). Built + deployed `ronin:internal`
    (served bundle carries the corrected preset URLs) on 2026-12-29. Brand
    stays Ronin.

## [0.11.3] - 2026-12-29
### Fixed
- Main-area pages could not scroll (same class of bug as 0012, reported on the
  dashboard): the dashboard, the flows/templates/knowledges list pages and the
  new-flow form had no bounded scroll container, so content taller than the
  viewport clipped with no way to reach it (core/patches/0014-main-layout-scroll.patch).
  A frontend audit of every route page classified them as either broken
  (the above) or already self-managing their own scroll (flow, template,
  resources, knowledge detail, flow-report — each sized to exactly the shell
  height with inner `overflow`). **Fix:** one bounded scroll container on
  `main-layout.tsx`'s Outlet (`h-[var(--app-shell-h,100svh)] overflow-y-auto`),
  mirroring the 0012 settings-layout fix. It is inert for the self-managing pages
  (they fit the height exactly, so it never overflows) and gives the broken pages
  a scroll region; sticky `AppHeader`s pin to the top of it. Frontend-only, no
  migration. Pages outside the app shell (login, oauth-result) are unaffected.

## [0.11.2] - 2026-12-29
### Fixed
- Main-area pages sat ~1.75rem under the usage status bar: flow, new-flow,
  resources, template, knowledge and the two settings detail editors, plus the
  shared markdown-editor field, sized their full-height containers from the raw
  viewport (`100dvh`/`calc(100dvh-3rem|5rem)`) — values that predate the usage
  bar (0010) — so their bottom edge (composers, save bars, two-pane scroll areas)
  was hidden behind it (core/patches/0013-main-area-shell-height.patch). **Fix:**
  every in-shell container now measures `--app-shell-h`, the shell-height var that
  already excludes the status bar, matching the 0012 settings-layout fix. The
  login screen keeps `h-dvh` on purpose — it renders outside the app shell, with
  no status bar. Frontend-only, no migration.

## [0.11.1] - 2026-12-29
### Fixed
- Settings pages could not scroll: on every Settings sub-page, content taller
  than the viewport (first visible on the MCP Servers list) was clipped with no
  way to scroll to it (core/patches/0012-settings-scroll-fix.patch). **Cause:**
  below app-layout's single `overflow-hidden` box the whole column is
  `min-h`-only (SidebarProvider, SidebarInset), so a tall sub-page grew past the
  clip instead of scrolling. Main-area pages dodge this by giving their own body
  a definite height; the Settings sub-pages (sticky AppHeader + a plain `p-4`
  body) never had a bounded scroll container, and the usage status bar (0010)
  shrinking the shell height made the overflow easy to hit. **Fix:** one
  definite-height scroll container in `settings-layout.tsx`
  (`h-[var(--app-shell-h,100svh)] overflow-y-auto`, reusing the shell-height var
  that already excludes the status bar), so all sub-pages scroll and each sticky
  header pins to the top. Frontend-only, no migration.

## [0.11.0] - 2026-12-29
### Added
- Web-hacking MCP server presets: a one-click catalogue on the Settings → MCP
  Servers page (the page from core/patches/0004) that prefills the existing
  add-server form for known web-testing MCP servers — Playwright MCP (browser
  automation), Burp Suite MCP, OWASP ZAP MCP, and Caido MCP
  (core/patches/0011-mcp-presets.patch). **Why:** wiring a web tool in over MCP
  meant knowing the right transport, endpoint shape, and the two Ronin-specific
  gotchas by heart (see docs/mcp-web-tooling.md); the presets put that knowledge
  one click from the operator. Frontend-only, additive.
  - A static TS catalogue (`MCP_PRESETS`) plus a small picker shown only in the
    "Add MCP server" dialog (hidden when editing). Selecting a preset prefills
    transport (always `http` — Ronin speaks Streamable HTTP only), URL
    (`http://host.docker.internal:<port>/mcp`), a suggested name, and an empty
    headers row, so the operator only fills the endpoint/token and saves. It
    does **not** bypass the form's validation and does **not** auto-save.
  - Each preset carries a one-line description and a gotcha note aligned with
    docs/mcp-web-tooling.md: reaching a host tool over `host.docker.internal`
    needs `MCP_ALLOW_PRIVATE_EGRESS=true`; Burp and ZAP speak the legacy
    HTTP+SSE transport and need a host-side SSE→Streamable-HTTP bridge in front.
  - No backend, GraphQL, schema, or DB change — goose stays at the pin
    (20260722). Brand stays Ronin. Verified: built `ronin:internal` (upstream
    bfe9bf15, migration 20260722, frontend overlay compiled) and deployed on
    2026-12-29; the served bundle (`settings-mcp-*.js`) carries the preset
    catalogue and the container is healthy.

## [0.10.0] - 2026-12-28
### Added
- Live cost/token status bar: a persistent bottom bar across the authenticated
  app showing per-session (current flow) and global token usage — input, output,
  Σ total — plus a running $ cost, updating as a flow runs
  (core/patches/0010-usage-status-bar.patch). **Why:** cost was only visible on
  the flow dashboard as a static snapshot; operators wanted an always-on meter,
  and v0.8.0's `AGENT_COST_LIMIT_USD` ceiling now gives those numbers something
  to count toward. Frontend-only, additive.
  - New `components/shared/usage-status-bar.tsx` reuses the existing
    `usageStatsTotal` and `usageStatsByFlow` GraphQL queries (no schema change,
    no codegen) and the `formatTokenCount` / `formatCost` helpers; a hover
    tooltip gives exact figures. "Current session" tracks the flow in the URL
    (`/flows/:flowId`) and polls every 10s, because the backend exposes no usage
    subscription.
  - `components/layouts/app/app-layout.tsx` mounts the bar beneath the router
    outlet and sets `--app-shell-h: calc(100svh - 1.75rem)`; the sidebar
    primitive (`components/ui/sidebar.tsx`) now sizes its content column from
    that var (default `100svh` elsewhere) so the sticky-bottom flow/assistant
    composers sit above the bar, not behind it.
  - Clean-room generic UI capability (a usage meter is standard product
    practice); no CSI/CAI branding, assets or source. No Dockerfile change, no
    DB migration — goose stays at the pin (20260722). Verified: typecheck + lint
    + prettier clean; built `ronin:internal` (upstream bfe9bf15, migration
    20260722) and deployed on 2026-12-28, the served bundle renders the bar and
    the container is healthy.

## [0.9.0] - 2026-12-28
### Added
- Native `http_request` tool for the pentester agent
  (core/patches/0009-http-request-tool.patch). A repeater-grade raw-HTTP
  primitive: arbitrary method, URL, headers (including a spoofable `Host`) and
  body; the exact response handed back verbatim — status line, all response
  headers (sorted for cross-call diffing) and the body — with timing. Redirects
  are **not** followed by default (`follow_redirects`) so a 3xx and its
  `Location` can be inspected directly. A **per-flow cookie jar** replays cookies
  across calls, so a login on one call authenticates the next (stateful auth,
  access-control and session testing). **Why:** the engine could scrape a page
  (`browser`) or shell out through `terminal`, but had no first-class way to
  craft and diff raw requests — the core primitive behind IDOR, auth/access
  bypass, SSRF, request smuggling, injection reflection, open-redirect and
  business-logic testing.
- **Trust-boundary reuse — no parallel SSRF path.** The tool rides the exact
  egress guard patch 0005 introduced: `pkg/mcp` now exports
  `NewEgressGuardedClient`, and its dial-time error was made product/flag-neutral
  so both callers share it. Reaching a private, loopback or link-local address is
  refused unless the operator sets the new `HTTP_REQUEST_ALLOW_PRIVATE_EGRESS`
  (default `false`); turn it on for internal or lab targets. Being a
  `SearchNetworkToolType`, the tool sits on the external boundary, so the
  guardrails layer (patch 0006) screens its outbound arguments and inbound
  response when guardrails are enabled.
- **Design — no migration, no schema change.** The tool reuses the existing
  `MsglogTypeBrowser` operator-log type and adds no enum, table or query, so the
  live DB's goose level stays at the pinned `MIGRATION_LEVEL` (20260722). Its
  result is deliberately **off** the summariser allow-list — a pentester needs the
  exact bytes, not a summary — and is capped at 64 KiB with a truncation marker to
  bound context and log size. Offered only to the pentester executor.
- Clean-room reimplementation: original Go in Ronin's tool/registry/executor
  patterns; the ported behaviour is the generic capability of an HTTP
  request/response primitive. No third-party source was copied.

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

## [0.8.0] - 2026-12-28
### Added
- Hard per-flow cost ceiling (core/patches/0008-flow-cost-cap.patch). New
  `AGENT_COST_LIMIT_USD` (dollars, default `0` = unlimited): at or above it, a
  flow's agent chains stop **before their next model call** and the run is halted
  with `ErrCostLimitExceeded`, surfaced on the operator message log. **Why:**
  Ronin already *metered* per-flow cost but never *enforced* a ceiling, so a
  runaway or looping flow could bill without bound — an enforced cap is the one
  piece CAI's `CAI_PRICE_LIMIT` had that Ronin lacked.
- **Design — no migration, no new query.** The cap reads the existing
  `GetFlowUsageStats` per-flow cost aggregate (summed from `msgchains`), so there
  is no new table, column or query and the live DB's goose level stays equal to
  the pinned `MIGRATION_LEVEL` (20260722). Enforcement sits at the single agent-
  chain loop checkpoint (`pkg/providers/performer.go`), beside the existing
  iteration limit; because every chain of the flow tests the same cumulative
  total, one crossing halts the whole run as each further chain returns on its
  first iteration. Cost is metered *after* a call, so the ceiling can be overshot
  by at most one call — unavoidable without pricing a call in advance. A metering
  read error logs and lets that one iteration proceed (fail-safe, never fail-open
  silently nor crash the run).
- Clean-room reimplementation: original code in Ronin's patterns; the ported
  behaviour is the generic capability of a budget ceiling that halts an agent run.
  No third-party source was copied.

### Note
- The **turn / tool-call** half of this capability already shipped upstream:
  `MAX_GENERAL_AGENT_TOOL_CALLS` (100) and `MAX_LIMITED_AGENT_TOOL_CALLS` (20) cap
  iterations per agent chain. This release adds the missing **cost** ceiling; the
  two together are the hard cost/turn caps.

## [0.7.0] - 2026-12-28
### Added
- Guardrails activity / trips view: guardrail trips are now surfaced to the
  operator (core/patches/0007-guardrails-activity-view.patch). Every trip —
  prompt-injection flagged/blocked inbound, secret-leak flagged/blocked outbound —
  is written to the flow's operator message log and rendered in the flow UI as a
  distinct card (shield, amber for *flagged*, red for *blocked*, with the tool and
  the rule that matched). A **Guardrails** toggle in the flow header filters the
  stream to trips only — the trips view — with a live count. **Why:** in `warn`
  mode (the default action) a trip previously left no operator-visible trace at
  all; a security control the operator cannot see is not auditable.
- **Design — no migration.** Trips reuse the existing `advice` message-log type
  and the existing `messageLogAdded` subscription: no new table and no new enum
  value, so the live DB's goose level stays equal to the pinned `MIGRATION_LEVEL`
  (20260722) and the deploy is schema-safe. Message logs are a display stream and
  are never read back into agent context, so surfacing a trip cannot steer the
  model. The single surfacing point is the trip choke point in the tool executor,
  so an outbound block (which returns before any tool-call row is written) is
  recorded too. A stable line marker (`⟦guardrail⟧ kind|action|tool|rule`) lets
  the frontend recognise, parse and filter a trip; the backend constant and the
  frontend parser are kept in step.
- Clean-room reimplementation: original code in Ronin's patterns. The ported
  behaviour is the generic capability of surfacing agent-safety events to an
  operator timeline with a dedicated filter; no third-party source was copied.

## [0.6.0] - 2026-12-28
### Added
- Agent guardrails: an optional, off-by-default safety layer that screens the
  agent's **external tool boundary** (core/patches/0006-guardrails.patch). When
  `GUARDRAILS_ENABLED=true`, untrusted content returning from external tools (MCP
  servers, web/search) is scanned for **prompt-injection markers**, and outbound
  tool arguments are scanned for the **platform's own secrets** before they leave.
  `GUARDRAILS_ACTION` is `warn` (log + flag, continue — default) or `block`
  (withhold the content / refuse the call). **Why:** v0.5.0's MCP HTTP transport
  opened a new trust boundary (the backend ingesting remote content and making
  outbound calls); its intake flagged a guardrail layer as the pairing. This is
  capability gap #3 from the CAI port backlog.
  - New package `pkg/guardrails` — a process-global guard (built once at startup,
    like the shared anonymizer), with rules-based injection detection and a
    secret-leak scan that reuses `config.GetSecretPatterns()` as the single source
    of truth. A nil/disabled guard is a no-op, so screening adds nothing when off.
  - Hooked in the tool-call executor (`pkg/tools`): inbound screening on results
    from external-boundary tools (MCP `mcp__*`, web/search), outbound screening on
    their arguments. Sandbox-internal tools (terminal, file, code) are not screened
    in this cut — running offensive commands is the job; the guard defends against
    hijack via untrusted tool/web output and against exfiltrating platform secrets.
  - Deliberate first-cut choices (operator-approved): **warn by default** (a hard
    block mid-engagement is disruptive on a live platform; block is opt-in);
    **rules-first** detection (cheap, deterministic — an LLM-as-judge mode can layer
    on later and would couple to the future cost-cap feature); **tool-call layer
    first** (extensible to the message/controller layer later).
  - Trips are logged with flow/task/subtask context. Off by default; when off,
    behavior is byte-for-byte v0.5.0. No Dockerfile change, no DB migration. New
    env vars mirrored in `.env.example`, `docker-compose.yml`, `config_test.go`.
  - Clean-room reimplementation: guardrails is a generic agent-safety capability
    (input/output-guardrail + tripwire pattern; prompt-injection defense), built
    from standard practice and public references — not from CAI's proprietary
    `src/cai` (only `src/cai/agents` is MIT; the rest is non-commercial-licensed,
    so a close port would be prohibited for a commercial product). Tests:
    injection warn/block, secret-leak detection, benign-not-tripped, disabled/nil
    no-op.

## [0.5.0] - 2026-12-28
### Added
- MCP HTTP transport: agents can now consume **remote (URL-based) MCP servers**,
  not just stdio subprocesses (core/patches/0005-mcp-http-transport.patch). An
  operator adds a server with a `url` (and optional `headers`) instead of a
  `command`; Ronin connects over **Streamable HTTP** (MCP spec revision
  2025-03-26), runs the same initialize → tools/list handshake, and exposes the
  remote tools identically (`mcp__<server>__<tool>`, same logging/tracing). This
  completes the transport half of MCP that the stdio-first cut (0003/0004) left as
  a follow-up. **Why:** remote MCP servers need no runtime baked into the image
  and are how most hosted MCP integrations are delivered.
  - Transport abstraction: the manager now holds a transport-agnostic `session`,
    satisfied by both the stdio `*Client` and a new Streamable HTTP client
    (`pkg/mcp/http_client.go`). Transport is inferred per entry — `command` →
    stdio, `url` → http — and the GraphQL layer validates exactly one is set.
  - **SSRF baseline** (decided over a configurable allowlist): the HTTP transport
    refuses connections whose resolved IP is loopback, link-local or private,
    checked at dial time so a hostname that resolves inward — including via DNS
    rebinding — is still rejected. Override with `MCP_ALLOW_PRIVATE_EGRESS=true`
    to reach an MCP server on the host or a trusted LAN. The manager management
    ops stay admin-only (`settings.admin`), MCP stays off by default.
  - Legacy HTTP+SSE transport (spec 2024-11-05) is intentionally not implemented;
    a server offering only that is reported `failed` like any unreachable server.
  - Frontend: the **Settings → MCP Servers** Add/Edit dialog gains an explicit
    stdio|HTTP transport selector; HTTP servers take a URL and header key/value
    rows (mirroring the stdio env editor). `unsupported` now means an entry with
    neither a command nor a url.
  - No Dockerfile change (HTTP needs no baked runtime) and no DB migration (the
    file-based store carries `url` and now `headers`). Store stays at goose ==
    the pin. New env var mirrored in `.env.example` and `docker-compose.yml`.
  - Clean-room reimplementation written against the open MCP/HTTP wire protocol;
    behavior reference was CAI's `MCPServerStreamableHttp`. No third-party source
    vendored. Tests: hermetic Streamable HTTP round-trip over both JSON and SSE
    responses, auth-header passthrough, and the egress guard (blocks private,
    allows public, honors the override).

## [0.4.0] - 2026-12-28
### Added
- MCP server management UI: a dedicated **Settings → MCP Servers** page with full
  CRUD over Model Context Protocol servers (core/patches/0004-mcp-frontend.patch).
  Admins can add, edit, enable/disable and delete stdio MCP servers (command,
  args, env) from the web UI and see each server's live connection status and the
  tools it exposes. **Why:** v0.3.x wired MCP into every agent, but servers could
  only be configured through the `MCP_SERVERS` env var or a static file, which
  needs a redeploy to change; the ask was a page to manage them at runtime.
  - Backend: new GraphQL `mcpServers` query and `createMCPServer` /
    `updateMCPServer` / `deleteMCPServer` mutations, all gated on the
    `settings.admin` privilege — MCP servers run arbitrary subprocess commands and
    their env may hold secrets, so non-admins must not manage them. Resolvers in
    `pkg/graph/mcp.go` + `schema.resolvers.go`; schema in `schema.graphqls`
    (regenerated gqlgen + frontend graphql-codegen).
  - Persistence is **file-based** (JSON at `MCPStorePath()`, default
    `<DataDir>/mcp-servers.json`), deliberately NOT a new DB table: that keeps the
    live DB's goose level equal to the pin (`MIGRATION_LEVEL=20260722`) with no new
    migration, preserving the build's schema-safety guarantee. The store is seeded
    once from the inline `MCP_SERVERS` config when the file is absent; thereafter
    the UI is the source of truth.
  - The MCP manager (`pkg/mcp/manager.go`) was reworked for CRUD: thread-safe
    List/Enabled/Upsert/Delete, atomic persist (temp + rename), and per-server
    status tracking (connected / disabled / unsupported / failed). Mutations are
    refused while `MCP_ENABLED=false`.
  - Clean-room reimplementation: the page follows Ronin/PentAGI's existing
    settings-page patterns (Apollo query/mutation hooks, shadcn primitives); no
    third-party source was copied.

### Changed
- `core/docker/Dockerfile.overlay` now builds the patched frontend. Previously the
  overlay compiled only the Go backend and reused the stock SPA from the base
  image, so UI changes could not ship. A new `frontend` build stage (node:24,
  `corepack pnpm install --frozen-lockfile` + vite build) produces `dist`, and the
  final stage replaces `/opt/pentagi/fe` with it. **Why:** the MCP page is the
  first Ronin-owned UI change and needs a real frontend build baked into the image.
  - The frozen install needs `pnpm-workspace.yaml` (it carries the dependency
    `overrides` the lockfile was pinned against), so the stage copies it alongside
    `package.json` and `pnpm-lock.yaml`; omitting it aborts the install with
    `ERR_PNPM_LOCKFILE_CONFIG_MISMATCH`.

## [0.3.2] - 2026-12-28
### Changed
- Broadened MCP tool injection (core/patches/0003-mcp-client.patch) from the
  coder and pentester agents to every agent-role executor: `assistant`,
  `primary_agent`, `installer`, `searcher`, `generator`, `refiner`, `memorist`,
  and `enricher`, in addition to the existing `coder` and `pentester`.
  **Why:** a live end-to-end test showed the flow planner routing a file-read
  subtask to the `installer` agent, which (scoped out) had no MCP tools and
  failed — so MCP tools never reached the agent that actually ran. Making every
  task-executing and interactive agent MCP-capable removes the dependency on how
  the planner routes work, which is what "bring the MCP ecosystem into Ronin"
  needs in practice.
  - Deliberately excluded: `GetCustomExecutor` (a generic builder whose tool set
    is fully caller-specified; auto-injecting would violate its contract) and
    `GetReporterExecutor` (emits a single structured report via a barrier tool
    and has no execution tools — external tools do not belong there and could
    stop it from finishing the report).
  - Still fully off unless `MCP_ENABLED=true`; each executor only gains tools
    when the MCP manager has connected servers.

## [0.3.1] - 2026-12-28
### Added
- Node.js runtime (nodejs + npm) in `core/docker/Dockerfile.overlay`, so the
  MCP client can launch stdio MCP servers published as npm packages via `npx`
  (e.g. `@modelcontextprotocol/server-filesystem`). **Why:** 0.3.0 shipped the
  MCP client code but the base image had no Node, so the most common class of
  stdio MCP servers could not actually start in a deployed image. Installed as
  root then dropped back to the unprivileged `pentagi` user; `npx` cache points
  at the mounted data volume (`NPM_CONFIG_CACHE=/opt/pentagi/data/.npm`).
- `backend/pkg/mcp/integration_test.go` (added to 0003-mcp-client.patch, gated
  behind the `mcp_integration` build tag): live end-to-end test that drives the
  real `@modelcontextprotocol/server-filesystem` through the manager and asserts
  a `read_file` round-trip. Kept out of the default test tier (needs node/npx
  and npm-registry egress).

### Deployment note
- The live deployment compose must declare the MCP passthrough vars
  (`MCP_ENABLED`, `MCP_SERVERS`, `MCP_SERVERS_CONFIG_PATH`, `MCP_CALL_TIMEOUT`)
  in the `pentagi` service `environment:` block; `--env-file` only feeds
  compose substitution, so a var absent from that block never reaches the
  container. These were added to the upstream reference compose in 0.3.0 but
  must also exist in the operator's own compose for the feature to turn on.

## [0.3.0] - 2026-12-28
### Added
- core/patches/0003-mcp-client.patch — MCP (Model Context Protocol) client:
  the `pentester` and `coder` agents can call tools exposed by external MCP
  servers as if they were built-in tools. **Why:** bring Ronin toward parity
  with agent frameworks that already consume MCP servers, reusing the large
  and growing ecosystem of MCP tools without hand-writing each integration.
  Clean-room reimplementation in original Go, written against the open MCP
  wire protocol (stdio transport); no third-party client source vendored.
  - New `backend/pkg/mcp/`: a synchronous JSON-RPC-2.0-over-stdio client
    (initialize / tools/list / tools/call, per-call timeout, process kill on
    timeout) and a process-wide manager that reads an mcp.json-shaped config,
    connects to each stdio server once, and aggregates their tools. A server
    that fails to connect is skipped with a warning; the flow runs on the rest.
  - `backend/pkg/tools/mcp.go`: bridges discovered MCP tools into the agent
    executor — one `llms.FunctionDefinition` + handler per tool, namespaced
    `mcp__<server>__<tool>` (sanitized, capped at 64 chars) so it can never
    collide with a built-in; results flow through the normal tool-call log,
    Langfuse observation and anonymizer path. Injected only into the
    pentester and coder executors.
  - Config: `MCP_ENABLED` (default false), `MCP_SERVERS` (inline JSON) and
    `MCP_SERVERS_CONFIG_PATH` (file of the same shape), `MCP_CALL_TIMEOUT`
    (default 60s), mirrored in `.env.example`, `docker-compose.yml` and
    `config_test.go`. **Additive and off by default:** with no servers set the
    tool set and every flow are byte-for-byte unchanged.
  - Trust boundary (documented in `.env.example` and the config comment): a
    stdio MCP server runs as a subprocess on the backend host, OUTSIDE the
    Docker pentest sandbox, so it is operator-configured only.
  - Verified: patch applies over the pin; compiles in the pinned Go toolchain;
    `pkg/mcp` + `pkg/tools` + `pkg/config` tests green (hermetic stdio
    round-trip included); built and deployed as `ronin:internal` (upstream
    bfe9bf15, migration 20260722) on 2026-12-28, container healthy with MCP
    off (regression-safe). NOT yet exercised end to end through a live flow:
    the backend image ships no stdio runtime (node/npx/python), so running an
    npx/pip-based MCP server from inside the container needs a runtime baked
    into the overlay first. The HTTP/SSE transport (connects to a URL, no local
    runtime) is the planned follow-up and is the more container-friendly path.
  - No DB migration.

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
