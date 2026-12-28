---
name: docker-compose-splitter
description: Split a monolithic docker-compose.yml into per-service compose files for multi-VM enterprise deployment. Use when converting a single compose stack into separate compose/db.yml, compose/n8n.yml, compose/mattermost.yml files, each running on its own VM with network-based inter-service communication.
---

# Docker Compose Splitter

## Pattern

Monolith → per-service files in `compose/` folder:

```
compose/
├── db.yml         # Postgres only
├── n8n.yml        # n8n only, connects to db over network
├── mattermost.yml # Mattermost only, connects to db over network
└── edge.yml       # Caddy + Cloudflare Tunnel (optional, public exposure)
```

## Rules

1. **Shared services** (Postgres) go in `db.yml` — other services reference it by hostname, not `depends_on`
2. **`depends_on` with `condition: service_healthy`** only works within the same compose file — across VMs, use healthcheck polling or retry logic
3. **Networks**: define an external network in each file so containers can reach each other across VMs:

   ```yaml
   networks:
     default:
       external:
         name: brain_net
   ```

   Create once on the DB VM: `docker network create brain_net`

4. **Environment variables**: each file loads the same `.env` — keep secrets centralized
5. **Volumes**: named volumes are per-host — each VM manages its own
6. Keep the original monolithic file as `docker-compose.all.yml` for local dev reference

## Validation

Run `docker compose -f compose/<svc>.yml config --quiet` for each file after splitting.
