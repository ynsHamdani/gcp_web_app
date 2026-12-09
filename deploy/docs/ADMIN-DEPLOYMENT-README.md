# GCP Web App — Docker Deployment Guide for Administrators

This guide is the operational entry point for running the GCP Web App with Docker Compose. It covers:

1. Local-only testing on the machine that runs Docker.
2. Testing from other computers on a trusted LAN.
3. University-hosted Ubuntu VM deployment.
4. Linux cloud-server deployment.
5. The responsibilities of the application maintainer and infrastructure administrator.

The application stack consists of three Linux containers:

- `app`: Dash/Flask application served by Gunicorn.
- `titiler`: TiTiler raster API served by Uvicorn.
- `caddy`: reverse proxy for browser requests to the app and raster API.

The primary database configuration uses Neon PostgreSQL/PostGIS. The application and TiTiler communicate over a private Docker Compose network. Raster files and Caddy state use named Docker volumes.

> **Important:** this repository contains a working *local-test configuration*, not a complete public-production security configuration. Do not expose it directly to the public internet without completing the production checklist in this guide and reviewing the TiTiler exposure model.

---

## 1. Choose the hosting target

The same Linux Docker image and Compose architecture can run on:

| Hosting target | Docker Engine | Where to run Docker commands |
|---|---|---|
| Windows 10/11 workstation | Docker Desktop with Linux containers | Windows PowerShell |
| Windows Server 2022 | Linux Docker Engine inside WSL2 Ubuntu, or a separate Linux VM | Ubuntu/WSL shell or Linux VM shell |
| University Ubuntu VM/server | Native Linux Docker Engine | Linux shell |
| External Linux VPS/cloud VM | Native Linux Docker Engine | Linux shell |

This project uses Linux images (Micromamba/Python, TiTiler and Caddy Alpine). Native Windows Server containers are not a substitute for the Linux Docker Engine used by this project.

For Windows Server 2022, Docker Desktop is not the deployment target. If WSL2 cannot run because the VMware host does not expose nested virtualization, request a dedicated Ubuntu VM from infrastructure IT instead of trying to run this Linux stack with a native Windows container runtime.

**The shell must connect to the Docker Engine that will build and run the containers.** A Windows Docker CLI and a Docker CLI inside WSL2 may point to different engines.

---

## 2. Prerequisites

On the target Linux host, install:

- A supported Linux distribution (Ubuntu 24.04 LTS is the reference target).
- Docker Engine.
- Docker Compose v2 plugin.
- Git.
- Outbound network access to GitHub and the configured PostgreSQL provider.
- Enough disk space for the container image, application uploads and generated rasters.

For an administrator-managed Linux server, follow Docker's official installation instructions for the target Ubuntu release. Do not install Docker Desktop on a Linux server.

Check the installation:

```bash
docker version
docker compose version
docker info
git --version
```

If Docker requires elevated privileges, either prefix commands with `sudo` or arrange an approved Docker group policy. Membership of the `docker` group is effectively root-equivalent; only trusted administrators should receive it.

---

## 3. Get the deployment branch

The portable Docker setup is maintained on:

```text
deployment/docker-portable
```

Clone it:

```bash
git clone --branch deployment/docker-portable --single-branch https://github.com/ynsHamdani/gcp_web_app.git
cd gcp_web_app
```

For a long-running Linux deployment, keep the repository under the Linux filesystem, for example `/opt/gcp_web_app` or `/srv/gcp_web_app`, rather than a Windows-mounted `/mnt/c` path.

The repository contains:
- `environment.docker.yml`: Linux runtime environment.
- `deploy/docker/Dockerfile`: shared application/TiTiler image.
- `deploy/docker/compose.yaml`: app, TiTiler and local Caddy stack.
- `deploy/config/*.example*`: configuration templates, not credentials.
- `deploy/scripts/`: Docker preflight checks.
- `deploy/docs/`: detailed operating notes.

---

## 4. Configure the application and Neon connection

Create the local configuration files from the examples:

```bash
cp deploy/config/.env.docker.example deploy/config/.env.docker
cp deploy/config/database.neon.example.yaml deploy/config/database.yaml
```

Edit both files locally.

### 4.1 Application settings

In `deploy/config/.env.docker`, set:

- A strong, unique `GCP_SECRET_KEY`.
- A different strong, unique `RASTER_SIGNING_KEY`.
- `APP_ENV` and cookie settings appropriate to the selected deployment mode.
- `TITILER_PUBLIC_URL` appropriate to the address used by the browser.

Generate each secret independently, for example:

```bash
python3 -c 'import secrets; print(secrets.token_urlsafe(48))'
```

Run it twice. Never reuse the database password for either application secret.

### 4.2 Database settings

In `deploy/config/database.yaml`, configure the Neon host, database name, restricted application runtime username and password.

For Neon, preserve the TLS requirements in the supplied example (`sslmode: require` and `channel_binding: require`) unless the database administrator explicitly instructs otherwise.

Do not place secrets in Git, an image, a README, shell history, screenshots or support messages.

### 4.3 Confirm local configuration is ignored by Git

```bash
git check-ignore -v deploy/config/.env.docker deploy/config/database.yaml
git ls-files deploy/config/.env.docker deploy/config/database.yaml
```

The first command should show ignore rules. The second should print no paths. If either credential-bearing file is tracked, stop and correct that before committing or pushing.

---

## 5. Mode A — Local-only test on the Docker host

This is the default configuration supplied in this branch.

The Caddy service is published as:

```text
127.0.0.1:8080 -> container port 80
```

This means the app can be opened from a browser running on the Docker host itself, but is not published to other computers on the LAN.

### 5.1 Preflight

On Linux/Ubuntu/WSL2:

```bash
bash deploy/scripts/check-local-docker.sh
```

On Windows PowerShell using Docker Desktop's Linux-container backend:

```powershell
.\\deploy\\scripts\\check-local-docker.ps1
```

### 5.2 Build and start

```bash
docker compose -f deploy/docker/compose.yaml build app
docker compose -f deploy/docker/compose.yaml up -d
docker compose -f deploy/docker/compose.yaml ps
```

### 5.3 Open the application

On the machine running Docker, open:

- Application: `http://localhost:8080/login`
- TiTiler docs through Caddy: `http://localhost:8080/tiles/docs`

The browser-facing tile endpoint is configured through `TITILER_PUBLIC_URL=http://localhost:8080/tiles`. Inside the Docker network, the application reaches TiTiler at `http://titiler:8000`.

### 5.4 Inspect status and logs

```bash
docker compose -f deploy/docker/compose.yaml ps
docker compose -f deploy/docker/compose.yaml logs --tail=100 app titiler caddy
```

To follow the logs:

```bash
docker compose -f deploy/docker/compose.yaml logs -f app titiler caddy
```

Use Ctrl+C to stop following logs; this does not stop the containers.

### 5.5 Stop safely

```bash
docker compose -f deploy/docker/compose.yaml down
```

This removes the containers/network but retains named volumes. Do **not** use `down -v` during normal testing or upgrades; it deletes named volumes, including application data.

---

## 6. Mode B — Temporary LAN test from other computers

Use this only on a trusted, controlled network and only when infrastructure/security policy allows it.

The default Compose file intentionally binds Caddy to loopback:

```yaml
ports:
  - "127.0.0.1:8080:80"
```

For a temporary LAN test, create a local override file such as `deploy/docker/compose.lan-test.yaml` (do not change the default local configuration):

```yaml
services:
  caddy:
    ports:
      - "8080:80"
```

Then validate and restart using both Compose files:

```bash
docker compose \
  -f deploy/docker/compose.yaml \
  -f deploy/docker/compose.lan-test.yaml \
  config --quiet

docker compose \
  -f deploy/docker/compose.yaml \
  -f deploy/docker/compose.lan-test.yaml \
  up -d
```

A colleague on the same permitted LAN can then try:

```text
http://<server-private-ip>:8080/login
```

The host firewall must allow TCP 8080 from the approved test clients/subnet. The network must route those clients to the server.

This is an HTTP test only. Do not use it for credentials or real research data on an untrusted network. Do not leave this temporary override active as the production setup. Revert to the default local Compose file after the test:

```bash
docker compose -f deploy/docker/compose.yaml up -d
```

For normal shared access, use the HTTPS deployment stage below.

---

## 7. Mode C — Hosted deployment with a DNS hostname and HTTPS

The local Caddyfile is intentionally generic:

```caddyfile
:80 {
    encode zstd gzip

    handle_path /tiles/* {
        reverse_proxy titiler:8000
    }

    handle {
        reverse_proxy app:8050
    }
}
```

It listens on HTTP port 80 **inside the Caddy container**. The local Compose file publishes that listener only on host loopback port 8080. Therefore, the current combination is suitable for local testing, not direct LAN/public access.

### 7.1 What changes for a hostname?

For a hosted deployment, create a separate production Caddyfile, for example `deploy/docker/Caddyfile.production.example`:

```caddyfile
{$APP_DOMAIN} {
    encode zstd gzip

    handle_path /tiles/* {
        reverse_proxy titiler:8000
    }

    handle {
        reverse_proxy app:8050
    }
}
```

The hostname is supplied through an environment variable, not hardcoded into the application source. When Caddy receives a real domain name, it can manage HTTPS automatically if its certificate-validation requirements are met.

A production Compose override should:
- Publish Caddy on host TCP 80 and 443 (not the app or TiTiler ports).
- Keep application and TiTiler ports internal to the Compose network.
- Mount the production Caddyfile read-only.
- Persist Caddy `/data` and `/config` volumes.
- Set the browser-facing `TITILER_PUBLIC_URL=https://<hostname>/tiles`.
- Set `SESSION_COOKIE_SECURE=true`.
- Retain the internal `APP_BASE_URL=http://app:8050` and `TITILER_URL=http://titiler:8000`.

Do not modify the currently working local Compose and Caddy files just to prepare for a future hostname. Keep local and hosted configurations separate.

### 7.2 What infrastructure IT must provide on a university server

For internal university/VPN access, ask IT to:
1. Provide a stable server IP address and confirm its routing.
2. Create an internal DNS A record for the chosen hostname.
3. Permit inbound TCP 443 from the required staff/VPN networks to the server. TCP 80 may also be needed for some certificate validation methods or redirects; agree this with IT.
4. Provide a university CA certificate and chain for the hostname, or confirm an approved DNS-01 method for a publicly trusted certificate.
5. Confirm whether Windows/Linux host firewall rules are centrally managed or can be configured by the server administrator.

The server administrator then:
- Configures the host firewall for the approved sources and ports.
- Installs/configures the production Caddyfile and certificate/key if using the university CA.
- Ensures only Caddy is exposed to the approved network.
- Keeps Docker volumes, secrets and logs protected.

An internal-only hostname does not automatically qualify for a publicly trusted certificate via HTTP validation. The university CA is usually the natural option for an internal hostname.

### 7.3 What is required on a public cloud Linux VM?

For a cloud VM with a public IP:
1. Register or use a domain name and create an A/AAAA record pointing to the VM.
2. Allow TCP 80 and 443 in the cloud firewall/security group and Linux host firewall.
3. Run Caddy with the real hostname and persistent `/data` and `/config` volumes.
4. Caddy can obtain and renew a publicly trusted certificate automatically, provided DNS and reachability are correct.

A cloud provider supplies the VM/network service; it does not necessarily register your domain or configure your DNS zone automatically.

### 7.4 Important production security work before publishing

The current local Caddy route to `/tiles` is a convenience reverse proxy, not a complete security boundary for a public service. Before external exposure:
- Restrict TiTiler operations and remote URL fetching to the application's intended signed raster workflow; do not allow arbitrary URL fetching.
- Add request-size, concurrency and rate controls appropriate for raster workloads.
- Keep app/TiTiler ports unpublished on the host.
- Set production secrets and `SESSION_COOKIE_SECURE=true`.
- Review authentication, authorization, CSRF/session behaviour and trusted proxy settings.
- Verify Neon runtime credentials use least privilege and TLS.
- Configure persistent-data backup and restore, including raster uploads and Caddy state.
- Test restart and recovery after host reboot.
- Apply OS and image security updates and monitor logs/disk usage.

Do not treat a successful local test as proof that the service is ready for public internet exposure.

---

## 8. Data persistence and backups

The default Compose file declares these named volumes:

- `app_data`: application uploads and generated/runtime raster files under `/app/data`.
- `caddy_data`: Caddy certificates and other persistent state.
- `caddy_config`: Caddy configuration state.

Inspect the volumes:

```bash
docker volume ls
```

The optional PostGIS stack has a separate `postgres_data` volume.

Named volumes survive `docker compose down` and container recreation. They do not replace backups. For production, establish scheduled backups, an off-host copy, retention rules and a tested restore procedure. Coordinate Neon database backups separately from application raster-file backups.

---

## 9. Routine administration

Run commands from the repository root and use the same Compose files that were used to deploy.

**Status**

```bash
docker compose -f deploy/docker/compose.yaml ps
```

**Logs**

```bash
docker compose -f deploy/docker/compose.yaml logs --tail=200 app titiler caddy
```

**Restart services**

```bash
docker compose -f deploy/docker/compose.yaml restart
```

**Pull updated base images and rebuild**

```bash
docker compose -f deploy/docker/compose.yaml build --pull app
docker compose -f deploy/docker/compose.yaml up -d
```

Review release notes and run acceptance tests before updating a production instance. Back up persistent data before a significant application or dependency upgrade.

**Do not run `docker compose down -v` as a routine restart/upgrade command.**

---

## 10. Acceptance checklist

Before declaring a local test successful:
- [ ] Docker Engine and Compose v2 respond from the intended shell.
- [ ] The Compose configuration validates.
- [ ] App, TiTiler and Caddy containers become healthy/running.
- [ ] Login works against the intended database.
- [ ] Admin/student authorization behaves as expected.
- [ ] A test GCP can be created, edited and retrieved.
- [ ] A small reference raster and historical raster can be uploaded.
- [ ] Raster tile requests work through the Caddy `/tiles` route.
- [ ] Uploaded/generated raster data survives container recreation.
- [ ] Logs do not expose passwords, tokens or sensitive user information.

Before a shared university deployment:
- [ ] IT has provided the hostname, routing and approved source networks.
- [ ] HTTPS certificate is trusted on client devices.
- [ ] Only Caddy is reachable from client networks.
- [ ] TiTiler exposure has been security-reviewed.
- [ ] Backups and recovery have been tested.
- [ ] Startup after host reboot has been verified.
- [ ] The institution has approved the data-hosting location and access model.

---

## Related guides

- [Local Docker runbook](docker-local.md)
- [Docker Engine locations and shell selection](docker-engines.md)
- [Database connection options](database-options.md)
- [Production deployment notes](production-notes.md)
- [Deployment configuration templates](../config/README.md)
