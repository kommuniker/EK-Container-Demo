# Caddyfile

This file configures Caddy as a local reverse proxy for the development environment. Caddy listens on container port 80, which Docker Compose publishes as host port 8081.

The root path confirms that Caddy is running. The `/app/` path forwards requests to the Go app on port 8080 inside the workspace container. The dev container starts the Go app automatically with `make dev-start`.

It relates directly to:

- `.devcontainer/docker-compose.yml`, which runs the Caddy service and publishes the port.
- `main.go`, which serves HTTP on port 8080 by default.
- `README.md`, which documents the direct app URL and the proxied Caddy URL.
