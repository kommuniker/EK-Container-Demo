# docker-compose.yml

This file defines the services that make up the development environment:

- `workspace`: the Go dev container where students edit, run, test, and migrate the app.
- `postgres`: the local database used for migration and seed exercises.
- `caddy`: the reverse proxy that publishes the app through host port 8081.

It relates directly to:

- `.devcontainer/devcontainer.json`, which tells devcontainer tooling to use the `workspace` service.
- `.devcontainer/Caddyfile`, which configures the reverse proxy.
- `Makefile`, whose database targets use the `DATABASE_URL` provided here.
- `db/migrations/001_create_project_tasks.sql` and `db/seed.sql`, which run against the Postgres service.
