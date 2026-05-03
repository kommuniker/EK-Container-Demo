# devcontainer.json

This file tells VS Code and other devcontainer tools how to open the project inside the `workspace` service from Docker Compose.

It sets the workspace folder, forwards useful ports, adds the Node feature for npm-based dev CLIs, installs editor extensions, installs Claude Code, Codex, and Gemini CLI during container creation, and keeps their auth directories in named Docker volumes so logins can survive container rebuilds.

It relates directly to:

- `.devcontainer/docker-compose.yml`, which defines the services.
- `Makefile`, which provides the commands students run inside the container.
- `README.md`, which explains the dev-container workflow.
