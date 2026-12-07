# Mamba environments for GCP Web App

Two portable, Conda-compatible Mamba environment definitions are provided:

- `environment.docker.yml`: production runtime dependencies shared by the Dash app and TiTiler services.
- `environment.development.yml`: the same runtime stack plus `pytest` for local development and tests.

The geospatial/native stack is installed through `conda-forge`; Dash, TiTiler, Gunicorn, Uvicorn and rio-cogeo are installed through pip, matching the package sources used in the inspected working environment where practical.

## Create the developer environment (Windows CMD or PowerShell)

```powershell
mamba env create -f environment.development.yml
mamba activate gcp-web-dev
python -m pytest -q
```

To update it after editing the YAML:

```powershell
mamba env update -f environment.development.yml --prune
```

## Production/Docker environment

The Docker build should create the runtime environment from `environment.docker.yml` using a Linux Mamba/Micromamba image. Do not copy the existing Windows environment export or `pip freeze` output into the image: those exports include platform-specific build paths and packages unrelated to the application's runtime.

## Maintenance notes

- Keep the runtime dependency blocks in both YAML files aligned.
- Add developer-only tools to `environment.development.yml`, not `environment.docker.yml`.
- Add packages only after confirming that application code or an operational command imports/uses them.
- These files are a clean starting specification based on the uploaded environment exports and source import review. They still need a clean Linux build and runtime/test verification before being treated as the final production lock.
- Package versions are pinned to the observed working environment where practical; native Linux builds will be resolved by conda-forge rather than reusing Windows binaries.
