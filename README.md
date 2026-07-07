# Nextcloud on Docker Swarm

Production-oriented **Nextcloud** stack for Docker Swarm: PostgreSQL, Redis (session store), app, and background cron — with optional **Traefik**, **LDAP/AD TLS**, and **node placement**.

Extracted and generalized from a private infrastructure setup for public reuse.

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    overlay: net                          │
│                                                          │
│  ┌──────────┐   ┌──────────┐   ┌─────────────────────┐  │
│  │ Postgres │   │  Redis   │   │  Nextcloud (app)    │  │
│  │   db     │   │ sessions │   │  + cron sidecar     │  │
│  └──────────┘   └──────────┘   └──────────┬──────────┘  │
│                                              │             │
└──────────────────────────────────────────────┼─────────────┘
                                               │ traefik-net (optional)
                                               ▼
                                         Traefik / reverse proxy
```

| Service | Role |
|---------|------|
| `db` | PostgreSQL 17 |
| `redis` | PHP session handler (AOF persistence) |
| `app` | Nextcloud Apache image |
| `cron` | Nextcloud background jobs (`/cron.sh`) |

## Requirements

- Docker Swarm (manager node for deploy)
- Enough disk for named volumes: `pgdata`, `redisdata`, `ncdata`
- For Traefik variant: existing `traefik-net` overlay network

## Quick start

```bash
cd nextcloud-swarm
cp .env.example .env

# Set passwords and your domain:
# POSTGRES_PASSWORD=...
# REDIS_PASSWORD=...
# NEXTCLOUD_ADMIN_PASSWORD=...
# NEXTCLOUD_TRUSTED_DOMAINS=cloud.example.com
# NEXTCLOUD_OVERWRITEHOST=cloud.example.com

chmod +x scripts/*.sh
make deploy
make status
```

Open `https://<your-domain>` and log in with `NEXTCLOUD_ADMIN_USER` / `NEXTCLOUD_ADMIN_PASSWORD`.

## Stack variants

| File | Use case |
|------|----------|
| `docker-stack.yml` | **Default** — no Traefik, no placement constraints |
| `examples/docker-stack.traefik.yml` | Traefik labels + HTTPS redirect + Cal/CardDAV |
| `examples/docker-stack.hostname.yml` | Pin all services to one Swarm node by hostname |
| `examples/docker-stack.ldap.yml` | Mount LDAP TLS CA for Active Directory integration |

### Traefik (production)

```bash
# In .env:
STACK_FILE=examples/docker-stack.traefik.yml
NEXTCLOUD_NODE_HOST=your-swarm-node
TRAEFIK_ROUTER_RULE=Host(`cloud.example.com`) || Host(`cloud.local`)
TRAEFIK_NETWORK=traefik-net

make deploy
```

Traefik middlewares included (from Nextcloud + Traefik best practices):

- HTTPS redirect
- Cal/CardDAV `.well-known` redirect
- HSTS + `X-Forwarded-Proto` headers

### Single-node hostname

```bash
NEXTCLOUD_NODE_HOST=nextcloud
STACK_FILE=examples/docker-stack.hostname.yml
make deploy
```

### LDAP / Active Directory TLS

1. Copy your CA to `certs/ldap-ca.pem` (and optionally `certs/ldap-ca.cer`)
2. Build image with LDAP tools (optional but recommended):

```bash
make build-image
# NEXTCLOUD_IMAGE=nextcloud-swarm:34-apache
```

3. Deploy:

```bash
STACK_FILE=examples/docker-stack.ldap.yml
make deploy
```

4. Configure LDAP in Nextcloud admin UI (Apps → LDAP user and group backend)

## Configuration reference

See [`.env.example`](.env.example) for all variables.

| Variable | Description |
|----------|-------------|
| `POSTGRES_PASSWORD` | PostgreSQL password (Swarm secret) |
| `REDIS_PASSWORD` | Redis auth + PHP session ini |
| `NEXTCLOUD_ADMIN_PASSWORD` | Initial admin password (first install only) |
| `NEXTCLOUD_TRUSTED_DOMAINS` | Space-separated trusted domains |
| `NEXTCLOUD_OVERWRITEHOST` | Public hostname behind reverse proxy |
| `TRUSTED_PROXIES` | Proxy CIDRs for Nextcloud |

Passwords are stored as **Docker Swarm secrets** (`*_FILE` env vars in containers).

## Scripts

| Script | Description |
|--------|-------------|
| `scripts/bootstrap.sh` | Create secrets + render `redis-session.ini` config |
| `scripts/deploy.sh` | Bootstrap + `docker stack deploy` |
| `scripts/status.sh` | Service health overview |
| `scripts/remove.sh` | Remove stack (`REMOVE_RESOURCES=true` to purge secrets) |
| `scripts/build-image.sh` | Build extended image from `docker/Dockerfile` |

## Custom image

The optional `docker/Dockerfile` adds `ldap-utils`, `traceroute`, and related tools on top of the official Nextcloud image — useful for LDAP debugging.

```bash
make build-image
```

## Data & backups

Volumes are Swarm-scoped:

- `${STACK_NAME}_pgdata` — database
- `${STACK_NAME}_redisdata` — Redis AOF
- `${STACK_NAME}_ncdata` — Nextcloud files and config

Backup Postgres:

```bash
docker exec $(docker ps -q -f name=nextcloud_db) \
  pg_dump -U nextcloud nextcloud > nextcloud-backup.sql
```

## Updating

```bash
# Update image tag in .env, then:
make deploy
```

To change `redis-session.ini` or LDAP configs:

```bash
make remove
REMOVE_RESOURCES=true make purge   # if configs are locked
make deploy
```

## Differences from the original private stack

| Original | This repo |
|----------|-----------|
| Private registry images | Official `nextcloud`, `postgres`, `redis` images |
| Hardcoded passwords | Swarm secrets + `.env` |
| Fixed hostnames / domains | Configurable via `.env` |
| LDAP CA bundled | User supplies `certs/ldap-ca.pem` |
| GitLab CI deploy | `make deploy` / scripts |

## Troubleshooting

```bash
make status
docker service logs -f nextcloud_app
docker service logs -f nextcloud_db
docker service logs -f nextcloud_cron
```

**502 behind Traefik**: ensure `traefik-net` exists and the app service is running on that network.

**Session errors**: verify `REDIS_PASSWORD` in `.env` matches the Redis secret; re-run bootstrap after password changes.

**LDAP TLS failures**: check CA path in `config/ldap.tls.conf` and certificate in `certs/`.

## License

MIT — see [LICENSE](LICENSE).

## Security

See [SECURITY.md](SECURITY.md).
