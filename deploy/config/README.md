# Deployment configuration files

Keep the `*.example.yaml` and `*.example` templates in Git. Copy the template
for the selected option to the ignored active filename:

- `.env.docker.example` -> `.env.docker`
- `database.neon.example.yaml` -> `database.yaml` (primary path)
- `database.host-postgres.example.yaml` -> `database.yaml` (host PostgreSQL)
- `database.docker-postgres.example.yaml` -> `database.yaml` (only after the database bootstrap stage)
- `.env.postgres.example` -> `.env.postgres` (optional local PostGIS container)

The local `.gitignore` in this folder excludes `.env.docker`, `.env.postgres`
and `database.yaml` from Git. Never commit actual credentials.
