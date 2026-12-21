---
name: internal-vpn-deploy
description: Deploy services internal-only with WireGuard VPN for remote executive access. Use when setting up a LAN-only deployment where employees access services directly on internal IPs and executives connect via WireGuard VPN. No public internet exposure of chat or workflow services.
---

# Internal + VPN Deployment

## Access model

- **Employees**: on office LAN → access services directly (e.g. `http://n8n.internal:5678`, `http://mattermost.internal:8065`)
- **Executives**: WireGuard VPN → same internal network
- **No public exposure**: no Cloudflare Tunnel, no open ports for chat/n8n

## WireGuard service (commented until needed)

```yaml
wireguard:
  image: linuxserver/wireguard:latest
  cap_add: [NET_ADMIN, SYS_MODULE]
  environment:
    - SERVERURL=${VPN_DOMAIN} # public IP or vpn.example.com
    - SERVERPORT=51820
    - PEERS=exec1,exec2,exec3
    - INTERNAL_SUBNET=10.13.13.0/24
    - ALLOWEDIPS=10.0.0.0/24 # office LAN subnet
  ports:
    - "51820:51820/udp"
  volumes:
    - wireguard_config:/config
  sysctls:
    - net.ipv4.conf.all.src_valid_mark=1
```

## Finding ALLOWEDIPS on mobile

- iPhone: Settings → Wi-Fi → (i) → IP + Subnet Mask → e.g. `192.168.1.0/24`
- Android: Settings → Wi-Fi → network → Advanced → same

## Getting peer configs

After `docker compose up`, exec configs are at:

```
wireguard_config/peer_exec1/peer_exec1.conf
```

eguard_config/peer_exec1/peer_exec1.conf

```

Distribute these files to executives — import into WireGuard app.

## When to add public exposure later

Uncomment Caddy + cloudflared in compose, configure Cloudflare Tunnel public hostname → internal service. Keep Mattermost internal-only regardless.
```
