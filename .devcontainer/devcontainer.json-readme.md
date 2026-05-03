# devcontainer.json

This file tells VS Code and other devcontainer tools how to open the project inside the `workspace` service from Docker Compose.

It sets the workspace folder, forwards useful ports, installs editor extensions, and keeps Claude Code, Codex, and Gemini CLI auth directories in named Docker volumes so logins can survive container rebuilds.

The CLIs themselves are installed in `.devcontainer/Dockerfile`, so they are present as soon as the rebuilt workspace container starts. If an older container is already running, rebuild it before expecting `claude`, `codex`, or `gemini` on `PATH`.

`postStartCommand` runs `make dev-start`, which starts the Go app in the background if it is not already running.

It relates directly to:

- `.devcontainer/docker-compose.yml`, which defines the services.
- `Makefile`, which provides the commands you run inside the container.
- `README.md`, which explains the dev-container workflow.
