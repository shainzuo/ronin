---
name: ctf-methodology
description: Use at the START of any CTF session, when switching targets, or when asking what to do next. Master orchestrator for CTF play that combines a 5-phase methodology with CTF rules (authorized targets only, competition scope, no out-of-scope infrastructure). Routes to all other skills based on current phase. Also use when asking "what should I do next" or "where am I in this challenge."
---
# CTF Methodology: Workflow + Rules

Master orchestrator for capture-the-flag play. Combines a 5-phase workflow with the hard rule that everything you touch must be authorized by the CTF organizers.

## PART 0: RULES CONFIRMATION (Before Anything Else)

**Confirm what the CTF organizers authorized before touching anything.** The same technique is legal against the challenge targets and illegal everywhere else. Getting this wrong gets you disqualified or worse — answer it explicitly before Phase 0.

| Question | Answer must be "yes" |
|---|---|
| Did the organizers publish these targets as in-scope? | |
| Am I only scanning/probing the challenge hosts (no organizers' infra, no scoreboard, no other teams)? | |
| Am I not attacking other players' instances/flags? | |
| Am I not running automated scanners against out-of-scope hosts? | |

**Hard rule:** Before Phase 0 runs, write the authorized target list as the first line in your CTF notes. If the organizers didn't publish a target, ASK once. Don't assume — attacking out-of-scope infra is disqualification territory.

**CTF vs real-world:** CTF targets are intentionally vulnerable, often with no patch expectation, and flags are the goal (not business impact). Do **not** reuse CTF techniques against real/authorized pentest targets without re-validating scope and rules of engagement.

---

## PART 1: MINDSET (How to Think)

### Core Principle

CTF is not "run a scanner" — it is "solve the puzzle to get the flag." Think like the challenge author: what did they intend you to find, and what shortcut did they leave?

### 5 Ultimate Goals (Pick One Per Session)

1. **Flag capture** — read `flag.txt` / `flag{...}` / the challenge's secret string
2. **Confidentiality** — read data you shouldn't (source code, env vars, DB dumps)
3. **Integrity** — modify data you shouldn't (ticket price, user role, high score)
4. **Account takeover** — control another user's session/admin account
5. **RCE / code execution** — run commands on the server (often the path to the flag)

### Critical Thinking

- Frontend control disabled? Send the request directly via proxy.
- `user_role=user` cookie? Change to `admin`.
- `price=1000` in POST? Change to `1`.
- `<script>` blocked? Try `<img onerror=...>` or SVG XSS.
- `/api/v2/user` exists? Does `/api/v1/user` still work with weaker auth?
- `debug=true` hidden param? Flip it to `true` or `1`.

### What-If Experiments

- Skip checkout → hit `/checkout/success` directly.
- Skip 2FA → navigate to `/dashboard`.
- Sequential IDs? Try `id=1`, `id=2` → IDOR.
- UUID only? Find where UUIDs leak (referrer, JS, email), then retry.

---

## PART 2: WORKFLOW (What to Do)

### The 5-Phase Non-Linear Flow

```
+-------------------------------------------------+
|                                                 |
|  +----------+    +----------+    +----------+   |
|  | 1. RECON |---+| 2. MAP   |---+| 3. FIND  |   |
|  +----------+    +-----+----+    +-----+-----+   |
|       ^                |               |         |
|       |                v               v         |
|       |          +----------+    +----------+   |
|       +----------| 4. PROVE |---+| 5. FLAG  |   |
|                  +----------+    +----------+   |
|                                                  |
|  Non-linear: stuck at any phase -> go back       |
|  New endpoint found at phase 3 -> return to 2    |
|  WAF blocks at phase 4 -> origin IP from phase 1 |
+-------------------------------------------------+
```

### Phase 1: RECON — Maximize attack surface

**Goal**: Find what the challenge author exposed.

```
Subdomain enum -> DNS resolution -> HTTP probing -> Port scan -> Tech detect
```

| What you find | Next action |
|---|---|
| Live hosts with tech stack | Phase 2 (Mapping) |
| Known software (WordPress, Jira, old version) | Check CVEs + defaults immediately |
| Cloud resources (S3, Firebase, misconfigured buckets) | Test read/write/list permissions |
| Nothing after 5 min on a host | Skip, try next host |

**Command**: `/recon <target>` (only against authorized CTF targets)

### Phase 2: MAPPING & ANALYSIS — Understand the app like its author

**Checklist:**
- Map all endpoints (proxy sitemap + JS analysis)
- Identify auth model (cookie, JWT, OAuth, SAML?)
- Find business-critical flows (payment, registration, password reset, data export)
- Download and analyze JS files for hidden routes, secrets, logic
- Identify roles and permissions (user, admin, API keys)
- Note "weird" behaviors (anomalies in naming, errors, timing)

| What you find | Next action |
|---|---|
| JS files with interesting code | Taint analysis (sink → source) |
| OAuth/SAML auth | OAuth/SAML checklist |
| API with ID parameters | Phase 3, target IDOR |
| Complex business logic (payment, coupon) | Phase 3, target business logic |
| postMessage listeners | DOM analysis |

### Phase 3: VULNERABILITY DISCOVERY — Find the bug

**Error-based first, then blind-based.**

```
What input are you testing?
+-- ID parameter         -> IDOR checklist
+-- Search/filter/sort   -> SQLi / NoSQLi probing
+-- URL input/webhook/PDF -> SSRF checklist
+-- Reflected text       -> XSS (DOM or reflected)
+-- File upload          -> SVG XSS, web shell, path traversal
+-- Price/quantity/coupon -> Business logic, race conditions
+-- Login / 2FA / reset  -> Auth bypass
+-- Profile update API   -> Mass assignment
+-- Template editor      -> SSTI
+-- Nothing obvious      -> Fuzz with ffuf, error-based probing
```

1. Error-based first (`'`, `"`, `{{7*7}}`, `${7*7}`) — watch for 500s, stack traces.
2. No error? Time-based (`SLEEP(10)`, `; sleep 10;`) — watch response time.
3. No time diff? OOB (interactsh) — watch for DNS callback.
4. Still nothing? Boolean (`AND 1=1` vs `AND 1=0`) — watch content-length diff.

| What you find | Next action |
|---|---|
| Low-impact behavior | Chain it — find a connector gadget |
| Confirmed vuln (XSS, IDOR, SQLi) | Phase 4 (Prove) |
| Blocked by WAF/CSP/403 | Bypass techniques, then retry |
| Known software (CVE) | 1-day speed workflow |
| Nothing after 20 min | Rotate to next endpoint |

### Phase 4: PROVE & ESCALATE — Maximize impact

```
What did you find?
+-- XSS
|   +-- Steal cookie/token? -> Session hijack -> ATO
|   +-- HttpOnly cookie? -> Force email change via XHR -> ATO
|   +-- Self-XSS only? -> Find CSRF to trigger it
+-- IDOR
|   +-- Read PII? -> Automate scraping, show scale
|   +-- Change password/email? -> Direct ATO
+-- SSRF
|   +-- Reach cloud metadata? -> Extract keys -> RCE
|   +-- Internal port scan? -> Redis/K8s -> RCE
+-- SQLi
|   +-- Error-based? -> Extract passwords/tokens
|   +-- INTO OUTFILE? -> Web shell -> RCE
+-- Open Redirect
|   +-- OAuth flow? -> Token theft -> ATO
```

**After proving impact, check:**
- Can it work with 0-1 clicks? (minimize prerequisites)
- Does it affect all users or a specific role?

### Phase 5: FLAG — Capture it

**Goal**: Turn proof into the flag string.

- Read `/flag.txt`, `flag{...}`, env vars, or the challenge's secret endpoint.
- Submit the flag to the scoreboard before time expires.
- Record notes: what worked, what didn't (don't re-test with same techniques).

---

## PART 3: TOOL ROUTING BY PHASE

| Phase | Tools | Why |
|---|---|---|
| Recon: Subdomains | subfinder → amass → httpx | Passive → resolve → probe HTTP |
| Recon: URLs | gau + waybackurls → katana → uro | Archive → crawl → dedupe |
| Recon: JS | jsluice + mantra + trufflehog | Extract URLs/secrets → verify keys |
| Recon: Ports | rustscan (deep) | Full port sweep on interesting targets |
| Mapping: Params | arjun + paramspider + ParamMiner | Hidden params + archive mining |
| Mapping: JS code | jsluice → grep | Extract → static analysis |
| Discovery: Fuzz | ffuf + cewl | Target-specific wordlists beat generic |
| Discovery: XSS | kxss → dalfox | Which params reflect → scan only those |
| Discovery: SQLi | ghauri | Modern blind SQLi on ID-like params |
| Discovery: SSRF | interactsh-client | OOB listener for blind SSRF/XXE/RCE |
| Exploit: 403 | byp4xx or nomore403 | 20+ bypass techniques |
| Exploit: Takeover | subzy | CNAME against vulnerable services |
| Exploit: Cloud | s3scanner + aws CLI | Bucket permissions → metadata creds |
| Exploit: Secrets | trufflehog --only-verified | Only working keys (no false positives) |

---

## Part 4: CTF-Specific Discipline

- **One target at a time.** Don't scatter probes across every challenge.
- **20-minute rotation.** If no progress for 20 min, rotate endpoint → subdomain → vuln class → target.
- **Rabbit hole limit.** Max 45 min per parameter. Set a timer. If stuck, sleep on it.
- **Document negatives.** A confirmed "no bug here" is coverage proof.
- **No out-of-scope.** Never point tools at the scoreboard, organizers' site, or other teams.
- **No attacking other players.** Stealing another team's flag instance is disqualification.

---

## Related Skills & Chains

- **bb-methodology** — The bug-bounty workflow this CTF skill is adapted from; load it for the deeper 5-phase detail.
- **hunt-dispatch** — After rules are confirmed, hands off to fingerprint the target and load matching hunt-* skills.
- **evidence-hygiene** — Before any cookie/PII appears in screenshots, redact per protocol.
- **offensive-osint** + **web2-recon** — Phase 1 (Recon) delegates here for asset arsenal and live-host pipeline.

---

## Operator Notes

This skill is a clean-room reimplementation for CTF play. It describes *how a CTF session behaves* (authorized targets, 5-phase workflow, tool routing) — original text written to fit Ronin's skill conventions, no verbatim third-party source pasted in. CTF is lawful only against targets the organizers explicitly authorize.
