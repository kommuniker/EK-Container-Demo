# Makefile

This file collects common commands so you and a teammate do not have to memorize every Go, Docker, and Postgres command.

Important targets:

- `make run` starts the Go server during development.
- `make dev-start` starts the Go server in the background if it is not already running.
- `make check` runs tests and `go vet`.
- `make migrate` applies SQL migrations to the dev Postgres database.
- `make seed` loads the small shared demo dataset.
- `make install-ai-tools` reinstalls the dev-only Claude Code, Codex, and Gemini CLIs inside the dev container if the baked-in install needs repair.
- `make prod-build`, `make prod-run`, and `make size` demonstrate the production image.

It relates directly to `db/migrations/001_create_project_tasks.sql`, `db/seed.sql`, the root production `Dockerfile`, `.devcontainer/Dockerfile`, `main.go`, and the README instructions.
