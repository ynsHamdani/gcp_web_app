# Production deployment notes — not yet a production runbook

The files in this iteration are deliberately configured for local testing.
They are not a public production deployment configuration.

Before publishing the service, complete and test all of the following:

1. Use a real DNS name and configure Caddy automatic HTTPS. Publish host ports
   80 and 443 only after the domain resolves to the server and inbound firewall
   rules are correct. Persist Caddy's `/data` and `/config` volumes.
2. Set `APP_ENV=production`, `APP_DEBUG=false` and
   `SESSION_COOKIE_SECURE=true`.
3. Set `TITILER_PUBLIC_URL=https://YOUR_DOMAIN/tiles`; retain
   `TITILER_URL=http://titiler:8000` and `APP_BASE_URL=http://app:8050` for
   internal container communication.
4. Keep application secrets and `database.yaml` outside Git. Use separate
   random values for `GCP_SECRET_KEY` and `RASTER_SIGNING_KEY`.
5. Restrict TiTiler's ability to fetch arbitrary URLs and add rate/request
   controls before exposing `/tiles`. The local Caddy route is intentionally
   not an adequate public security boundary.
6. Verify database migrations, restricted runtime grants, backups, restore
   procedures, persistent raster storage, logs and restart behavior.
7. Rotate the Neon database password that was previously exposed in repository
   history if this has not already been done. Deleting the file from the latest
   commit does not erase its earlier Git history.

Production Compose overrides, domain-based Caddy configuration, service
hardening and schema-bootstrap automation will be prepared in later stages,
after the local Neon deployment is tested end to end.
