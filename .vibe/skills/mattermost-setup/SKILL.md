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

## Outgoing webhook (for n8n trigger)

1. Admin Console → Integrations → Outgoing Webhooks → Create
2. Trigger words: `@atliq-brain` (or `@mention`)
3. Callback URL: `http://n8n:5678/webhook/<your-mattermost-trigger-path>`
4. Content type: `application/json`

## Channel setup

Create channels: `sales`, `marketing`, `finance`, `leadership`, `brain-alerts`. Record channel IDs for `brain_config.channels` JSON.
