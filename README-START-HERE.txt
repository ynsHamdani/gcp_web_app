GCP Web App — Docker local deployment package

COPY CONTENTS INTO YOUR REPOSITORY ROOT.
This package adds:
  .dockerignore
  deploy/docker/
  deploy/config/
  deploy/scripts/
  deploy/docs/

It does not modify config.py, maps/raster.py, app1.py, your Mamba environment
files, migrations or application source code. It assumes the manual
TITILER_PUBLIC_URL separation from Stage 1 is already present.

Start with deploy/docs/docker-local.md and use Neon (Option A) for the first
local Docker acceptance test.
