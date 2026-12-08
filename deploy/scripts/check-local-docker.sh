#!/usr/bin/env bash
# Portable preflight for a Linux Docker Engine (native Linux or WSL2 Ubuntu).
# Run from any directory; the script locates the repository root itself.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
COMPOSE_FILE="deploy/docker/compose.yaml"
cd "$REPO_ROOT"

fail() {
  printf '\nERROR: %s\n' "$1" >&2
  exit 1
}

printf 'Repository: %s\n' "$REPO_ROOT"

# A Windows-mounted checkout works for the first test, but the Linux filesystem
# under $HOME is preferred for repeated builds and production operation.
case "$REPO_ROOT" in
  /mnt/*)
    printf 'NOTE: Repository is on a Windows-mounted filesystem. This is acceptable for the first test.\n'
    printf '      For repeated builds/production, prefer a clone under /home/<user>/projects/.\n'
    ;;
esac

command -v docker >/dev/null 2>&1 || fail "Docker CLI is not installed or is not on PATH in this Linux shell."

required_files=(
  "deploy/docker/Dockerfile"
  "deploy/docker/compose.yaml"
  "deploy/docker/Caddyfile"
  "deploy/config/.env.docker"
  "deploy/config/database.yaml"
  "environment.docker.yml"
)
missing=()
for file in "${required_files[@]}"; do
  [[ -f "$file" ]] || missing+=("$file")
done
if ((${#missing[@]})); then
  printf 'Missing required local files:\n' >&2
  printf '  - %s\n' "${missing[@]}" >&2
  fail "Create the local configuration files from the example templates before continuing."
fi

if ! docker info >/dev/null 2>&1; then
  cat >&2 <<'MSG'
Docker CLI is present, but the Docker Engine is not responding from this Linux shell.
For a systemd-enabled Ubuntu/WSL distribution, check:
  sudo systemctl status docker
  sudo systemctl start docker
If your installation uses a different service manager, start the Docker Engine
using that installation's normal service procedure, then retry this script.
MSG
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  fail "Docker Compose v2 plugin is unavailable in this Linux shell. Install the Docker Compose plugin for this Linux Docker Engine."
fi

printf '\nDocker context: '
docker context show
printf 'Docker Engine: '
docker info --format 'server {{.ServerVersion}} ({{.OperatingSystem}})'
printf 'Docker Compose: '
docker compose version --short

# Confirm both secret-bearing files are ignored without printing their contents.
if ! git check-ignore -q deploy/config/.env.docker; then
  fail "deploy/config/.env.docker is not ignored by Git. Add it to the repository .gitignore before proceeding."
fi
if ! git check-ignore -q deploy/config/database.yaml; then
  fail "deploy/config/database.yaml is not ignored by Git. Add it to the repository .gitignore before proceeding."
fi

printf '\nValidating Compose configuration...\n'
docker compose -f "$COMPOSE_FILE" config --quiet || fail "Compose configuration validation failed. Review the error above."

printf '\nOK: Linux Docker Engine, Compose v2, local configuration files and Compose definition are ready.\n'
