---
name: cloudflare-tunnel-setup
description: Configure Cloudflare Tunnel for public HTTPS access to self-hosted services. Use when creating a tunnel, adding public hostnames, setting DNS, debugging bad gateway errors, or routing traffic through cloudflared → Caddy → internal services.
---

# Cloudflare Tunnel Setup

## Create tunnel

1. Zero Trust → Networks → Tunnels → Create a tunnel → Cloudflared
2. Name it, copy the Docker run token → goes in `.env` as `CLOUDFLARE_TUNNEL_TOKEN`

## Add public hostname

1. On tunnel page → Public Hostnames → Add a public hostname
2. **Subdomain**: `chat` (or your choice)
3. **Domain**: select your domain
4. **Service type**: `HTTP`
5. **URL**: `caddy:80` (Caddy listens on 80/443, NOT 5678 or 8065)

## DNS

Ensure the A record for your subdomain is **Proxied** (orange cloud) in Cloudflare DNS.

## Debugging bad gateway

Check in order:

1. `docker compose ps` — all containers `Up` / `healthy`?
2. `docker compose exec caddy curl -s http://mattermost:8065/api/v4/system/ping` — Caddy can reach backend?
3. `docker compose logs cloudflared | tail -20` — tunnel reaching Caddy?
4. Tunnel Service URL in dashboard = `http://caddy:80`? (NOT `caddy:5678` or `mattermost:8065`)

## Common mistakes

- Tunnel URL points to wrong port (5678 instead of 80)
- Backend container restarted → stale DNS in Caddy → `docker compose restart caddy`
- Backend container in crash loop → fix backend first (e.g. missing database)
