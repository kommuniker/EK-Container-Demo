# docker-compose.yml

This file defines the services that make up the development environment:

- `workspace`: the Go dev container where you edit, run, test, and migrate the app.
- `postgres`: the local database used for migration and seed exercises.
- `caddy`: the reverse proxy that publishes the app through host port 8081.

It relates directly to:

- `.devcontainer/devcontainer.json`, which tells devcontainer tooling to use the `workspace` service.
- `.devcontainer/Dockerfile`, which builds the workspace image with Go, Node/npm, `psql`, Claude Code, Codex, and Gemini CLI.
- `.devcontainer/Caddyfile`, which configures the reverse proxy.
- `Makefile`, whose database targets use the `DATABASE_URL` provided here.
- `db/migrations/001_create_project_tasks.sql` and `db/seed.sql`, which run against the Postgres service.

Because the workspace image is built from `.devcontainer/Dockerfile`, rebuilding the dev container is what makes CLI changes such as a new Claude/Codex/Gemini version appear in the terminal.
