$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Push-Location $repoRoot
try {
    $requiredFiles = @(
        "deploy/docker/Dockerfile",
        "deploy/docker/compose.yaml",
        "deploy/docker/Caddyfile",
        "deploy/config/.env.docker",
        "deploy/config/database.yaml",
        "environment.docker.yml"
    )

    $missing = @($requiredFiles | Where-Object { -not (Test-Path $_) })
    if ($missing.Count -gt 0) {
        Write-Host "Missing required local files:" -ForegroundColor Red
        $missing | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
        throw "Create the local configuration files from deploy/config examples first."
    }

    $context = docker context show
    if ($LASTEXITCODE -ne 0) {
        throw "Docker CLI could not identify an active context."
    }

    docker info *> $null
    if ($LASTEXITCODE -ne 0) {
        throw @"
Docker Engine is not responding through this Windows shell/context ('$context').
If your engine is installed inside WSL2 Ubuntu, this is expected: Windows PowerShell
uses a Windows Docker endpoint (often the docker_engine named pipe), while the
Ubuntu engine is accessed from the Ubuntu shell. Run instead:
  bash deploy/scripts/check-local-docker.sh
inside the WSL Ubuntu distribution.
"@
    }

    docker compose version
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Compose v2 is not available for the active Windows Docker context."
    }

    git check-ignore -q deploy/config/.env.docker
    if ($LASTEXITCODE -ne 0) {
        throw "deploy/config/.env.docker is not ignored by Git. Protect it before proceeding."
    }
    git check-ignore -q deploy/config/database.yaml
    if ($LASTEXITCODE -ne 0) {
        throw "deploy/config/database.yaml is not ignored by Git. Protect it before proceeding."
    }

    docker compose -f deploy/docker/compose.yaml config --quiet
    if ($LASTEXITCODE -ne 0) {
        throw "Docker Compose configuration validation failed."
    }

    Write-Host "Docker Engine context '$context' and Compose configuration look OK." -ForegroundColor Green
}
finally {
    Pop-Location
}
