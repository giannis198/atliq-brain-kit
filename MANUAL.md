# AtliQ Brain Kit — Manual

Company second brain: n8n + local Postgres (pgvector) + Mattermost + generic LLM. Self-hosted, enterprise-ready.

## Architecture

```
Internet → Cloudflare Tunnel → Caddy → Mattermost (public chat app)
                                        │
            ┌───────────────────────────┴────────────────────────────┐
            │ outgoing webhook #1                outgoing webhook #2  │
            │ trigger "@atliq-brain" (#sales)    catch-all words      │
            │ → webhook/mattermost-trigger       (#brain-alerts)      │
            │                                   → webhook/approval-intake
            ▼                                                   ▼
     W2 answer / teach                                  W8 approval intake
     ├─ question → W3 brain agent → threaded reply      ├─ Parse reply
     │    (Groq/OpenRouter, brain_reader SQL, Tavily)    ├─ Find pending: joins
     ├─ unknown  → W4a owner ask (no reply intake yet)  │  mm_posts (postgres_fdw
     └─ remember → W4b teach with approval               │  → mattermost.posts) to
                 ├─ classifies department, @mentions     │  resolve the reply's
                 │  owner in #brain-alerts               │  thread root, matches
                 ├─ saves pending_approvals row          │  pending_approvals,
                 │  (keyed by ask post id)               │  excludes the bot
                 └─ reply loops back through W8 ─────────┘
                      approve → status=approved  → W4b → W1s store in memory
                      reject  → status=rejected   → W4b → "memory stays" reply
                      other   → "reply approve or reject" (threaded)
                                        │
                                        ▼
                          Postgres (internal :5433)
                          atliq_brain ── mm_posts FDW ──▶ mattermost DB
```

| Service       | Access                                              | Port        |
| ------------- | --------------------------------------------------- | ----------- |
| Mattermost    | Public via Cloudflare at `https://chat.example.com` | 8065        |
| n8n           | Internal only — Mattermost webhooks + VPN/SSH admin | 5678        |
| Postgres      | Internal — shared by n8n + Mattermost               | 5433 (host) |
| WireGuard VPN | Optional, exec admin access (commented out)         | 51820/udp   |

## Quick start

```bash
cd "01 Setup (Docker + Caddy + Cloudflare)"
cp env-example.txt .env   # fill in values
docker compose up -d
```

## Environment variables

| Var                                                   | Purpose                                                        |
| ----------------------------------------------------- | -------------------------------------------------------------- |
| `N8N_ENCRYPTION_KEY`                                  | n8n credential encryption key (48 hex chars)                   |
| `N8N_INTERNAL_HOST`                                   | n8n internal hostname for Mattermost webhooks (default: `n8n`) |
| `CHAT_DOMAIN`                                         | Public Mattermost domain (e.g. `chat.example.com`)             |
| `CLOUDFLARE_TUNNEL_TOKEN`                             | Cloudflare Tunnel token                                        |
| `VPN_DOMAIN`                                          | WireGuard public IP/domain (optional)                          |
| `POSTGRES_USER` / `POSTGRES_PASSWORD` / `POSTGRES_DB` | Postgres credentials                                           |

## Database setup

```bash
# Create schema
docker compose exec -T postgres psql -U $POSTGRES_USER -d $POSTGRES_DB < "../02 Database (Postgres)/1_create_tables.sql"

# Create Mattermost DB
docker compose exec -T postgres psql -U postgres -d postgres -c "CREATE DATABASE mattermost;"

# Import CSVs (sales data)
for csv in dim_customer dim_market dim_product sales_monthly_summary; do
  docker compose exec -T postgres psql -U $POSTGRES_USER -d $POSTGRES_DB \
    -c "\COPY $csv FROM STDIN WITH (FORMAT csv, HEADER true)" < "../02 Database (Postgres)/sales data (CSV)/$csv.csv"
done

# Seed data
docker compose exec -T postgres psql -U $POSTGRES_USER -d $POSTGRES_DB < "../02 Database (Postgres)/2_load_sample_company.sql"
```

## Cloudflare Tunnel setup

1. Zero Trust → Networks → Tunnels → Create tunnel → Cloudflared → copy Docker token
2. Public Hostnames → Add: subdomain `chat`, domain `example.com`, service `http://caddy:80`
3. DNS: `chat.example.com` A record → Proxied (orange cloud)

## n8n credentials to create

1. `Postgres (admin)` — host `postgres`, port 5432, user/password from .env
2. `Postgres brain_reader (read-only)` — same host, read-only role
3. `LLM API` — your LLM provider (OpenCode, Anthropic, etc.)
4. `Mattermost` — bot token from Mattermost admin
5. `Google Drive (AtliQ)` — OAuth for Drive API
6. `Google Gemini API` — embeddings
7. `Tavily API key` — web search (optional)

## Workflows to import

16 workflow JSONs in `05 n8n workflows (import these)/`. Import order (helpers first):
W1b, W1s, W2s → W3 → W4a, W4b, W5b → W0, W1, W2, W4c, W5, W6, W6b, W7 → W8.

Wiring: Mattermost webhook `@atliq-brain` (#sales) → W2 → {question: W3 agent | unknown: W4a owner ask | remember: W4b teach}. W4b posts the ask to #brain-alerts and saves a `pending_approvals` row; replies flow through webhook `approval-intake` (#brain-alerts) → W8 → W4b(action=approve|reject) → W1s store / decline. Scheduled: W1 hourly, W4c Friday, W6 Monday, W6b nightly (calls W3). W5 exposes everything over MCP.

## Key design decisions

- **Role-based access**: workflow looks up asker role from `people` table (never the AI). Unknown = `intern`.
- **RLS**: all tables have Row Level Security. `brain_reader` role is SELECT-only on sales tables, 5s timeout.
- **Conflict resolution**: newer > official > chat > plan. Owner-approved memory = official.
- **Self-improvement**: NO_ANSWER → W4a owner ask → store answer (reply intake not built yet). "remember" → classify dept → @mention owner in #brain-alerts → `pending_approvals` row (keyed by ask post id) → owner replies *approve*/*reject* in-thread → W8 intake → W4b stores or declines. Only `department_owners.owner_slack_id` can decide; the `status='pending'` guard makes duplicate replies no-ops.
- **LLM generic**: all model refs are `REPLACE_WITH_YOUR_MODEL`, credential `LLM API`, node `LLM Chat Model`.
- **MCP server**: generic — works with OpenCode or any MCP client. Source value `mcp`.

## Git workflow

- `main`: full demo kit with seed data
- `production`: enterprise (stripped, internal-only) — to be created
- Secrets scrubbed from history via `git filter-repo`. Never commit `.env`.

## Skills

Project-specific skills in `.vibe/skills/`:

- `n8n-mcp-workflow-edit` — live workflow edits via n8n-mcp: validate → atomic update → publish (draft-vs-active trap)
- `kit-workflow-sync` — export live workflows, scrub credentials to `REPLACE_WITH_*`, overwrite kit JSONs
- `mattermost-approval-flows` — the built approve/reject reply intake (W4b → pending_approvals → W8)
- `mattermost-setup` — container, database-first, bot, both outgoing webhooks
- `n8n-credentials` — exact credential names/types the workflows expect
- `workflow-import-order` — dependency graph for importing the 16 JSONs
- `n8n-workflow-migrate` — Slack→Mattermost conversion, LLM generic-ification
- `cloudflare-tunnel-setup` — tunnel, hostnames, DNS, bad-gateway debugging
- `docker-compose-splitter` — per-VM compose files
- `git-secret-scrubber` — filter-repo secret removal
- `pgvector-enterprise-setup` — DB setup, RLS, backups
- `internal-vpn-deploy` — hybrid public/internal + VPN pattern

## GitHub project

Kanban board: <https://github.com/users/giannis198/projects/7>
18 issues tracked, `ready-for-agent` label. Frontier: #10, #16, #17.

## Known issues / TODO

- Mattermost database must be created manually (`CREATE DATABASE mattermost;`)
- Cloudflare tunnel Service URL must be `http://caddy:80` (not `caddy:5678`)
- HTML guides still reference old demo stack (Supabase/ngrok/Claude cloud)
- Reply intake: **built and tested for the teach path** (W4b ↔ W8, see `mattermost-approval-flows`). Still open: W4a owner-ask answers, W5b decision approvals, and W7 exit-interview saves post asks to #brain-alerts but insert no `pending_approvals` row — their `Approved?`/save branches stay dormant until extended (insert rows with `kind` + add a W8 branch). Ask-timeout/expiry sweeps are not implemented; stale `pending` rows persist.
- Mentions and asker lookup need **Mattermost user ids** in `people.slack_user_id` and `department_owners.owner_slack_id` (seed sample still says "fill in Slack accounts")
- Per-service compose split not yet done (ticket #10)
- Production branch not yet created (ticket #17)
