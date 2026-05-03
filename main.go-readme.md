# main.go

This file contains the Go HTTP server used by the demo. It exposes:

- `/`, which returns `Hello world`.
- `/health`, which returns a small JSON health response.

It also sets sensible server timeouts and handles shutdown signals so the production container can stop cleanly.

It relates directly to:

- `main_test.go`, which tests the routes.
- `Dockerfile`, which compiles this code into the production image.
- `.devcontainer/Caddyfile`, which proxies local dev traffic to this server.
- `.github/workflows/ci.yml`, whose smoke test checks `/health`.
