# Local Docker runbook (Neon is the primary database)

This guide starts the Dash application, TiTiler and Caddy. The Compose stack
uses Linux containers and can run on a Linux Docker Engine in WSL2 Ubuntu,
Docker Desktop's Linux-container backend on Windows 10/11, or a native Linux
server. The current first acceptance path uses Neon; PostgreSQL host/container
options are documented separately.

## 1. Prerequisites

- A working Linux Docker Engine accessible from the shell you are using.
- Docker Compose v2 plugin for that same engine.
- The repository root contains `environment.docker.yml`.
- The manual `TITILER_PUBLIC_URL` separation has been completed in `config.py`
  and `maps/raster.py`.

**Important:** if Docker Engine is running inside WSL2 Ubuntu, run all Docker
commands from Ubuntu. A Windows PowerShell Docker CLI normally uses the Windows
named pipe, not the WSL engine's Unix socket. See `docker-engines.md`.

## 2. Select the repository location

For the first WSL test, your current Windows checkout is accessible from Ubuntu:

```bash
cd /mnt/c/my_dev/gcp_web_app_backup/gcp_web_app
```

This reuses the already-created local ignored configuration files. For regular
WSL development or production, a clone under the Linux filesystem (for example
`~/projects/gcp_web_app`) is preferred for filesystem performance.

## 3. Local configuration files

Ensure these files exist:

- `deploy/config/.env.docker`
- `deploy/config/database.yaml`

If you have not created them, copy the templates:

```bash
cp deploy/config/.env.docker.example deploy/config/.env.docker
cp deploy/config/database.neon.example.yaml deploy/config/database.yaml
```

Edit `.env.docker` and replace the two application secret placeholders with
independent values. Generate each using Python:

```bash
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Run the command twice. Do not reuse the Neon password or use the same value
for `GCP_SECRET_KEY` and `RASTER_SIGNING_KEY`.

Edit `database.yaml` with the Neon endpoint, database, restricted runtime user
and password. Keep `sslmode: require` and `channel_binding: require`.
Never print or commit either local configuration file.

## 4. Check Git protection

The repository `.gitignore` must ignore:

```gitignore
/deploy/config/.env.docker
/deploy/config/.env.postgres
/deploy/config/database.yaml
```

Check without printing file contents:

```bash
git check-ignore -v deploy/config/.env.docker deploy/config/database.yaml
```

## 5. Run the correct preflight for your shell

### WSL2 Ubuntu / Linux

```bash
bash deploy/scripts/check-local-docker.sh
```

### Windows PowerShell with Docker Desktop Linux containers

```powershell
.\deploy\scripts\check-local-docker.ps1
```

Do not run the PowerShell version to test a separate Docker Engine installed
inside WSL. Use the Bash version inside Ubuntu.

## 6. Build and start

Run these commands in the same shell that passed the preflight:

```bash
docker compose -f deploy/docker/compose.yaml build app
docker compose -f deploy/docker/compose.yaml up -d
docker compose -f deploy/docker/compose.yaml ps
```

The `app` service builds the shared Linux image from the root
`environment.docker.yml`; `titiler` reuses that image. Caddy proxies browser
requests to the application and TiTiler. The Dash container uses the internal
TiTiler address `http://titiler:8000`; browsers use the Caddy-facing URL
`http://localhost:8080/tiles`.

## 7. Inspect logs and test

```bash
docker compose -f deploy/docker/compose.yaml logs --tail=100 app titiler caddy
```

Open:

- `http://localhost:8080/login`
- `http://localhost:8080/tiles/docs`

Test login, student/admin workspaces, a small reference raster upload, a small
historical raster upload, tile rendering, and one test GCP create/edit.

## 8. Stop safely

```bash
docker compose -f deploy/docker/compose.yaml down
```

This stops/removes containers but keeps named volumes. Do not use `down -v`
during ordinary testing; it deletes named volumes including application data.

## Local-only boundary

The Caddy port is deliberately bound to `127.0.0.1:8080`. It is not exposed to
the LAN or public internet. Restrict TiTiler source access and add suitable
rate/request controls before publishing `/tiles`. Production HTTPS and public
host binding are a later, separately validated stage.
