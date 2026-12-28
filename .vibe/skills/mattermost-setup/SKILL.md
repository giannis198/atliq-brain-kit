---
name: mattermost-setup
description: Set up Mattermost Team Edition container backed by shared Postgres. Use when adding Mattermost to docker-compose, creating the mattermost database, configuring MM_SQLSETTINGS, creating bot accounts, or configuring outgoing webhooks for n8n integration.
---

# Mattermost Setup

## Container config

```yaml
mattermost:
  image: mattermost/mattermost-team-edition:latest
  environment:
    - MM_SQLSETTINGS_DRIVERNAME=postgres
    - MM_SQLSETTINGS_DATASOURCE=postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/mattermost?sslmode=disable&connect_timeout=10
    - MM_SERVICESETTINGS_SITEURL=https://${CHAT_DOMAIN}
    - MM_SERVICESETTINGS_ENABLELOCALMODE=true
  ports:
    - "8065:8065"
  volumes:
    - mattermost_config:/mattermost/config
    - mattermost_data:/mattermost/data
```

## Critical: create the database FIRST

`POSTGRES_DB` only creates one database. Mattermost needs its own:

```bash
docker compose exec -T postgres psql -U postgres -d postgres -c "CREATE DATABASE mattermost;"
```

Without this, Mattermost crashes in a restart loop: `pq: database "mattermost" does not exist`.

## Bot account

1. Mattermost Admin Console → Integrations → Bot Accounts → Create Bot
2. Name: `AtliQ Brain`, username: `atliq-brain`
3. Copy the bot token → use in n8n Mattermost credential

## Outgoing webhooks (two, both required)

Create via Admin Console → Integrations → Outgoing Webhooks → Create; content type `application/json` for both.

| #   | Channel        | Trigger words           | Callback URL                              | Feeds       |
| --- | -------------- | ----------------------- | ----------------------------------------- | ----------- |
| 1   | `#sales`       | `@atliq-brain`          | `http://n8n:5678/webhook/mattermost-trigger` | W2        |
| 2   | `#brain-alerts`| *(empty = catch-all)*   | `http://n8n:5678/webhook/approval-intake` | W8          |

- Empty trigger words fire on **every** post in the channel (verified empirically); W8 filters to thread replies and excludes the bot.
- Callbacks to internal hostnames require `MM_SERVICESETTINGS_ALLOWEDUNTRUSTEDINTERNALCONNECTIONS=n8n,172.16.0.0/12` in compose, else Mattermost refuses the URL — recreate the container after editing.
- Payload actually sent: `token, team_id, channel_id, user_id, user_name, post_id, text, trigger_word, timestamp` — **no `root_id`/`parent_id`**; thread resolution happens in n8n via the `mm_posts` FDW (see `mattermost-approval-flows`).
- SQL insert path (the Mattermost container has no shell — run psql from the host): table `outgoingwebhooks`; `id` + `token` are 26 chars (`openssl rand -hex 13`); `triggerwhen=0`; `triggerwords`/`callbackurls` are JSON arrays. **Restart the Mattermost container after direct DB inserts** — its webhook cache won't see them otherwise.

## Channel setup

Create channels: `sales`, `marketing`, `finance`, `leadership`, `brain-alerts`. Record channel IDs for `brain_config.channels` JSON.
