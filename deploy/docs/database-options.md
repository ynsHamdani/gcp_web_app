# Database connection options

The application continues to use `config.py` and `GCP_CONFIG_FILE`. Docker
Compose mounts one selected YAML file at `/app/deploy/config/database.yaml`.
Switching database providers therefore means selecting a different YAML
configuration, not changing application source code.

## Option A — Neon PostgreSQL (primary deployment path)

1. Copy `deploy/config/database.neon.example.yaml` to
   `deploy/config/database.yaml`.
2. Fill in the Neon endpoint, database name, restricted runtime username and
   password.
3. Keep `sslmode: require` and `channel_binding: require`.
4. Start the standard stack using `deploy/docker/compose.yaml`.

This is the supported path for the first Docker acceptance test.

## Option B — PostgreSQL installed on the host

1. Copy `deploy/config/database.host-postgres.example.yaml` to
   `deploy/config/database.yaml`.
2. The example uses `host.docker.internal:5432`, which is the hostname the
   application container uses to reach the Docker host.
3. Configure the host PostgreSQL server to listen on an interface reachable
   from Docker, add a narrowly scoped `pg_hba.conf` entry, and allow the
   connection through the host firewall.
4. Set SSL options to match the host PostgreSQL server.
5. Confirm that the target database already has the required application
   schema, migrations and runtime grants before starting the application.

The standard Compose file already adds a `host.docker.internal` host-gateway
entry for this option.

## Option C — PostgreSQL/PostGIS in Docker (optional local infrastructure)

The optional `deploy/docker/compose.postgres.yaml` starts a PostGIS 18 database
container. It is intentionally not part of the default Neon stack.

Create its local credentials file:

```cmd
copy deploy\config\.env.postgres.example deploy\config\.env.postgres
```

Edit `deploy\config\.env.postgres` and set a unique password. Start only the
optional database service:

```cmd
docker compose -f deploy/docker/compose.yaml -f deploy/docker/compose.postgres.yaml --profile postgres up -d db
```

Check it:

```cmd
docker compose -f deploy/docker/compose.yaml -f deploy/docker/compose.postgres.yaml ps
```

The database listens on `127.0.0.1:5433` on the host and `db:5432` on the
Compose network. Its data is kept in the named `postgres_data` volume. The
override adds a startup dependency so the app waits for the database health
check when the `postgres` profile is enabled.

**Important: this starts the PostgreSQL/PostGIS infrastructure only. It does
not yet create the GCP Web App schema, migrations, bootstrap account or
restricted runtime role. Do not copy the Docker-Postgres example into the
active `database.yaml` and point the app to it until the separate portable
schema/bootstrap stage is completed.** The current schema snapshot has
provider-specific ownership/grants, and migrations 003–010 are incremental.

The `gcp_web_admin` account in the local PostGIS example is the container's
bootstrap superuser. It is intended only for an isolated local database, not
for an internet-facing deployment. A future bootstrap step will create and
use a restricted runtime account.
