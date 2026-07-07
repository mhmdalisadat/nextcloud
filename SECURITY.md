# Security Policy

## Reporting vulnerabilities

Open a private security advisory on GitHub. Do not file public issues for security problems.

## Deployment notes

1. **Passwords**: Set `POSTGRES_PASSWORD`, `REDIS_PASSWORD`, and `NEXTCLOUD_ADMIN_PASSWORD` in `.env` before first deploy. Swarm secrets cannot be read back after creation.
2. **Admin password**: `NEXTCLOUD_ADMIN_PASSWORD` is only used on **first install**. Changing the secret later does not change the admin user password inside Nextcloud.
3. **TLS**: Terminate HTTPS at your reverse proxy (Traefik example) or add your own TLS layer. The app container serves HTTP on port 80.
4. **Trusted proxies**: Adjust `TRUSTED_PROXIES` to match your network layout.
5. **LDAP CA**: Only mount CA certificates you trust. Files in `certs/` are not included in this repository.
6. **Never commit `.env`** or certificate private keys.
