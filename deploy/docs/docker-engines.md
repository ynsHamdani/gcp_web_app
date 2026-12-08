# Supported Docker Engine locations

The application images are Linux images (Micromamba, Python, GDAL/Rasterio,
Dash, TiTiler and Caddy). The Dockerfile and Compose files are designed to be
portable across Linux Docker Engines. The shell used to run Docker commands
must talk to the engine that will build and run the containers.

## Platform guidance

| Host | Recommended engine for this application | Where to run Docker commands |
|---|---|---|
| Windows 10/11 workstation | Docker Desktop using its Linux-container backend, or a separately installed Docker Engine in WSL2 Ubuntu | PowerShell/CMD for Docker Desktop; Ubuntu shell for the WSL2 engine |
| Windows Server 2022 | Docker Engine installed inside Ubuntu on WSL2, or a dedicated Linux VM | Ubuntu/WSL2 shell or Linux VM shell |
| Native Linux server | Docker Engine + Compose v2 plugin | Linux shell |

Docker Desktop is not supported on Windows Server 2019/2022. The native
Windows Server Docker Engine documented by Microsoft is intended for Windows
containers; this project builds Linux images. On Windows Server 2022, use the
Linux Docker Engine inside WSL2 Ubuntu (which Windows Server supports) or a
Linux VM for this project.

## The important distinction: Docker client versus Docker Engine

A Docker CLI running in Windows PowerShell and a Docker CLI running in Ubuntu
WSL are not necessarily talking to the same daemon:

- Windows PowerShell commonly connects through the Windows named pipe
  `npipe:////./pipe/docker_engine`.
- Ubuntu WSL connects to the Linux Docker Engine through its Unix socket,
  commonly `/var/run/docker.sock`.

Starting an engine in WSL does not automatically create the Windows named
pipe. Therefore, a pipe-not-found error in PowerShell does not mean the WSL
Docker Engine is broken. Use the shell that owns the active engine.

## Preferred first test: Docker Engine in WSL2 Ubuntu

Your existing Windows checkout can be accessed from Ubuntu at:

```bash
cd /mnt/c/my_dev/gcp_web_app_backup/gcp_web_app
```

Run the preflight and Compose commands from that Ubuntu shell:

```bash
bash deploy/scripts/check-local-docker.sh
docker compose -f deploy/docker/compose.yaml build app
docker compose -f deploy/docker/compose.yaml up -d
docker compose -f deploy/docker/compose.yaml ps
```

For the first test, using `/mnt/c/...` avoids creating another copy of the
repository and preserves the local ignored configuration files you already
created. Docker builds from a Windows-mounted filesystem can be slower. For
repeated development and long-running deployment, prefer a clone under the
WSL Linux filesystem, for example `~/projects/gcp_web_app`, and recreate the
ignored local configuration files there.

If `docker ps` works in Ubuntu but the preflight cannot connect, inspect the
engine from Ubuntu:

```bash
docker context show
docker info
docker compose version
```

If your Ubuntu installation uses systemd, service status/start commands are:

```bash
sudo systemctl status docker
sudo systemctl start docker
```

Do not change `DOCKER_HOST` to an unauthenticated TCP endpoint as a workaround.

## Windows workstation with Docker Desktop

When Docker Desktop is running with Linux containers enabled, use PowerShell
from the repository root:

```powershell
.\deploy\scripts\check-local-docker.ps1
docker compose -f deploy/docker/compose.yaml build app
docker compose -f deploy/docker/compose.yaml up -d
docker compose -f deploy/docker/compose.yaml ps
```

The same `compose.yaml`, Dockerfile, environment and database configuration
are used. Only the client/engine connection differs.

## Windows Server 2022

Do not plan to install Docker Desktop on Windows Server 2022. Install/operate
Docker Engine inside the WSL2 Ubuntu distribution or use a Linux VM. Run the
same Bash commands from the corresponding Linux shell. When later preparing
public production access, we will separately configure Caddy's host binding,
firewall, DNS, HTTPS, persistent volumes, backups and restart policy.

The current local Caddy mapping is deliberately loopback-only and is not a
production/public binding.
