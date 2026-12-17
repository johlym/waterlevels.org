# AGENTS.md

## Cursor Cloud specific instructions

WaterPulse.org is a single Rails 8.1 / Ruby 4.0.10 app (USGS water-monitoring map). See `README.md` for the full stack and the canonical setup/run/test commands; this section only records non-obvious cloud-environment caveats.

The public host is `waterpulse.org`. Keep `waterlevels.org` and `www.waterlevels.org` as path-preserving redirects to `https://waterpulse.org`. Do not drop those redirects.

### Toolchain
- Ruby 4.0.10 is pinned by `.ruby-version` / `mise.toml` and managed by `mise`. Interactive shells activate it via `~/.bashrc` (`eval "$(mise activate bash)"`). Non-interactive shells need the same `eval` (or `export PATH="$HOME/.local/bin:$PATH"` then `eval "$(mise activate bash)"`). `ruby`, `bundle`, `rubocop`, `foreman`, `sidekiq` resolve through mise.
- Node/Yarn come from `nvm` (Node 24, pinned by `.nvmrc`, which satisfies `bin/dev`'s Node 20+ requirement); `corepack enable` provides Yarn 1.22.x. `/exec-daemon/node` may still be Node 22 on PATH — run `nvm use` (or `bin/dev`, which does that) when you need Node 24.
- The environment install script refreshes gems/JS deps, prepares the DBs, and runs `bin/rails archive:export_daily`, so those don't need reinstalling by hand on a fresh agent.

### Services (start script brings these up each boot)
- PostgreSQL: `sudo pg_ctlcluster 16 main start` (if `start` already ran, this is a no-op)
- Redis: `sudo redis-server --daemonize yes` (skip if `redis-cli ping` already returns `PONG`)
- The dev DB connects over the local Unix socket as OS user `ubuntu` (peer auth); a `ubuntu` superuser role exists in Postgres. `config/database.yml` sets no host/user for development, so this role is what makes `bin/rails` work locally.
- `bin/dev` is not started automatically; run it in a terminal when you need the app on `http://127.0.0.1:3000`.

### `.env` gotchas (file is gitignored; copy from `.env.example`)
- Do NOT keep an empty `DATABASE_URL=` line in `.env`. An empty value makes `bin/rails` abort with "Database URL cannot be empty" in development. Leave `DATABASE_URL` unset (delete the line) locally.
- Do NOT set `REDIS_URL` in `.env` when running the test suite. `dotenv` loads `.env` in the test env too, and a present `REDIS_URL` makes `test/lib/redis_config_test.rb` fail (it asserts the default). `RedisConfig` already defaults to `redis://127.0.0.1:6379/0`, so the app runs without it.
- Daily archive local defaults (`DAILY_ARCHIVE_STORE=local`) are safe in `.env` for `bin/dev`. The test suite ignores `DAILY_ARCHIVE_STORE=local` unless `DAILY_ARCHIVE_ALLOW_LOCAL_IN_TEST=1`. After seeding, run `bin/rails archive:export_daily` to populate `tmp/daily_archive` for R2-style `1y` / `3y` chart reads.
- `WATERPULSE_MCP_TOKEN` and `WATERPULSE_MCP_FRONT_DOOR` both gate the private read-only MCP at `POST /mcp`. The token is `openssl rand -hex 32` (64 hex chars); shorter than 32 bytes returns 404. The front-door value must match the Cloudflare `X-Blue-Alpha-Spooky` header and be at least 16 bytes; unset or shorter also returns 404. When both secrets are present, a cloud agent should `POST /mcp` with `Authorization: Bearer <token>` and `X-Blue-Alpha-Spooky: <front-door>` to ask about live station data (`search_stations`, `get_station`, `station_trend`, `series_summary`, `list_flooding`). Do not commit either secret.

### Seed data (preferred for local dev — offline, no API key)
- `bin/rails db:seed` (or `bin/rails db:reset`) loads `db/seeds/demo_state.rb`: 100 Washington stations with 30 days of 15-minute USGS-shaped data. This fully populates the map, state directory, gauge detail cards, trend charts, and measurement tables with no network access. The seed insert is large (~864k rows) and takes ~80s. Example gauge URL: `/gauges/wa` then any station, e.g. `/gauges/wa/99000099-upper-jade-iris-alder-creek-near-site-99`. Site `99000020` is seeded in major flood (gage height above the major stage) for offline flood-alert UI checks.

### Live data (optional)
- Live ingestion (`STATE=xx bin/rails usgs:bootstrap`, `usgs:backfill`) works against the public USGS API without `USGS_API_KEY` (the key is only sent if present) but is rate-limited. The scheduled pipeline needs Redis + Sidekiq. Sidekiq is NOT in `Procfile.dev`; run workers separately as needed: `bundle exec sidekiq -C config/sidekiq.yml` (default + scheduler), `config/sidekiq_sync.yml` (`sync`), `config/sidekiq_iv_repair.yml` (`iv_repair`), `config/sidekiq_iv_repair_scar.yml` (`iv_repair_scar`), `config/sidekiq_historical.yml` (`backfill`), `config/sidekiq_notifications.yml` (`notifications` — email alerts / digests).

### Run / lint / test (standard commands; details in `README.md` and `.github/workflows/ci.yml`)
- Run app (dev): `bin/dev` — Puma on `http://127.0.0.1:3000` plus esbuild and Tailwind watchers.
- Lint: `bin/rubocop`. Security: `bin/brakeman --no-pager` and `bin/bundler-audit`.
- Tests: `bin/rails test` (Postgres must be running; test DB prepared via `bin/rails db:test:prepare`).
