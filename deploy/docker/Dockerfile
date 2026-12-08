# Shared Linux runtime image for the Dash application and TiTiler.
# The environment file is maintained at the repository root.
FROM mambaorg/micromamba:2.10.0

ENV ENV_NAME=gcp-web-runtime \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Install the pinned Conda-forge + pip runtime environment first so Docker can
# cache this expensive layer while application source files continue changing.
COPY --chown=$MAMBA_USER:$MAMBA_USER environment.docker.yml /tmp/environment.docker.yml
RUN micromamba create --yes --file /tmp/environment.docker.yml \
    && micromamba clean --all --yes

# Copy application source. .dockerignore excludes credentials, local data,
# Git metadata, tests and bulky developer artifacts.
COPY --chown=$MAMBA_USER:$MAMBA_USER . /app

# The named Docker volume mounted at /app/data must be writable by the
# non-root Mamba user inside the application container.
USER root
RUN mkdir -p /app/data /app/deploy/config \
    && chown -R "$MAMBA_USER:$MAMBA_USER" /app/data /app/deploy/config
USER $MAMBA_USER

# Fail the image build early if the principal runtime packages are missing.
RUN micromamba run -n gcp-web-runtime python -c \
    "import dash, flask, rasterio, sqlalchemy, titiler.application; print('GCP Web runtime imports OK')"

# Keep the micromamba image's inherited entrypoint. It activates ENV_NAME
# before executing the command supplied by Docker Compose.
