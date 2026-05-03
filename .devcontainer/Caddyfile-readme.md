# Caddyfile

This file configures Caddy as a local reverse proxy for the development environment. Caddy listens on container port 80, which Docker Compose publishes as host port 8081, and forwards requests to the Go app on port 8080 inside the workspace container.

It relates directly to:

- `.devcontainer/docker-compose.yml`, which runs the Caddy service and publishes the port.
- `main.go`, which serves HTTP on port 8080 by default.
- `README.md`, which documents the direct app URL and the proxied Caddy URL.
