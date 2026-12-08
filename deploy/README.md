# Deployment assets

- `docker/` — Linux Dockerfile, Compose stack, optional PostGIS service and Caddy reverse proxy.
- `config/` — safe example templates. Local secrets and selected database configuration are ignored by Git.
- `scripts/` — Bash preflight for WSL2/Linux Docker Engine and PowerShell preflight for a Windows Docker Engine context.
- `docs/` — local runbook, supported Docker Engine locations, database modes and production prerequisites.

The Dockerfile and Compose definitions are designed for Linux containers and
are portable across supported Linux Docker Engines. Choose the shell/CLI that
connects to the engine you intend to use. For Windows Server 2022, use Docker
Engine inside WSL2 Ubuntu or a Linux VM; Docker Desktop is not supported on
Windows Server.

The primary local acceptance path uses Neon. The optional PostGIS Compose
file starts database infrastructure only; portable schema/bootstrap and
restricted runtime-role setup must be completed before using it as the app DB.
