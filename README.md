# ronin

**ronin** is the product brand for this reproducible overlay-build system that
produces a customised, per-client offensive-security platform. Your engine changes
live as **patches on top of a pinned upstream**; each client gets its own layer
on top of a shared core. No fork, no vendored upstream tree, no secrets in git.

## Model

```
image(client) = upstream@PIN  +  core/patches/*  +  clients/<client>/patches/*  +  clients/<client>/config
```

A build is reproducible from two coordinates: this repo's git SHA and the
`UPSTREAM` commit pin. `build.sh` stamps both (plus client + date) as Docker
labels on every image, so a running container traces back to an exact state.

## Layout

- `UPSTREAM` — pinned upstream commit, base image, Go image, migration level.
- `core/patches/` — shared changes every client inherits (your IP).
- `core/docker/Dockerfile.overlay` — compiles only the patched binary onto the base image.
- `clients/_template/` — scaffold for a new client.
- `clients/<name>/` — `client.env` (no secrets), optional `patches/`, `provider-config/`.
- `scripts/` — `build.sh`, `deploy.sh`, `revert.sh`, `new-client.sh`.

## Usage

```bash
scripts/new-client.sh acme          # scaffold clients/acme
scripts/build.sh acme               # upstream@pin + core + acme patches -> pentagi:acme
scripts/deploy.sh acme              # swap running container to pentagi:acme (no root .env needed)
scripts/revert.sh                   # back to the stock base image
```

## Bumping upstream

1. Update `UPSTREAM_COMMIT` (and `BASE_IMAGE` tag if it moved) in `UPSTREAM`.
2. `scripts/build.sh <client>` — it re-applies every patch and **stops if one no
   longer applies** (upstream moved under it); re-roll that patch against the new pin.
3. **Migration safety:** before deploying, confirm your live DB is at the new
   pin's level — `MAX(version_id)` in `goose_db_version` must equal
   `MIGRATION_LEVEL`. If upstream added migrations, plan a DB backup + migration
   step; the overlay build itself applies none.
4. Deploy, verify, tag a release, add a CHANGELOG entry.

## Making a new change (new patch)

1. `cd .upstream` (or a fresh clone at the pin), edit the Go source.
2. `git diff > ../core/patches/000N-short-name.patch` (core = all clients) or
   into `clients/<name>/patches/` (one client only).
3. `scripts/build.sh <client>`, test, CHANGELOG entry, commit.

## Licensing / commercial use

Upstream PentAGI source is MIT (see `UPSTREAM-LICENSE.txt`, `NOTICE`). MIT permits
commercial use, modification and redistribution **with the copyright + permission
notice preserved**. The upstream EULA is primarily acceptable-use (authorized
targets only; GDPR/CCPA is the deployer's responsibility) and states forks are
not endorsed by VXControl. For a commercial, per-client product: ship under your
own branding (not "PentAGI"), keep the MIT notice, pass acceptable-use terms to
clients, and — because money + third-party distribution are involved — get the
sublicense/sell wording and branding reviewed by a lawyer. This file is not legal advice.
