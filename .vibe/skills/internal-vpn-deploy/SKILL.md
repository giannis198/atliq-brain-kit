---
name: internal-vpn-deploy
description: Hybrid deployment — public Mattermost chat app via Cloudflare Tunnel + Caddy, internal-only n8n + Postgres, optional WireGuard VPN for executive admin access. Use when setting up a deployment where the chat app is publicly accessible to employees from anywhere, but n8n workflow engine and Postgres stay on the internal network.
---

# Hybrid Public + Internal Deployment

## Access model

```
Internet → Cloudflare Tunnel → Caddy → Mattermost (public chat app)
                                          │
                                          │ outgoing webhook
                                          ▼
                                    n8n (internal, :5678)
                                          │
                                          ▼
                                    Postgres (internal, :5433)
```

- **Mattermost**: public at `https://${CHAT_DOMAIN}` — employees access from anywhere
- **n8n**: internal only — reached by Mattermost outgoing webhooks, admin via VPN/SSH tunnel
- **Postgres**: internal only — n8n and Mattermost connect over Docker network
- **WireGuard VPN** (optional): executives access n8n admin UI + Postgres from anywhere

## Mattermost public exposure

Caddy proxies to `mattermost:8065` on ports 80/443. TLS is terminated by Cloudflare (origin→Caddy is plain HTTP, Caddy→Mattermost is internal HTTP). Configure the Cloudflare Tunnel public hostname: `chat.example.com` → `http://caddy:80`.

## n8n internal configuration

- `N8N_PROTOCOL=http`, `N8N_HOST=n8n` (Docker service name)
- Mattermost outgoing webhook points to `http://n8n:5678/webhook/<path>`
- No public ports exposed for n8n
- Admin access: SSH tunnel (`ssh -L 5678:localhost:5678 user@server`) or WireGuard VPN

## WireGuard VPN (commented until needed)

Same config as before — `SERVERURL`, `PEERS`, `INTERNAL_SUBNET`, `ALLOWEDIPS`. Executives get `.conf` files from `wireguard_config/peer_*/` volume.

## Finding ALLOWEDIPS on mobile

- iPhone: Settings → Wi-Fi → (i) → IP + Subnet Mask
- Android: Settings → Wi-Fi → network → Advanced
