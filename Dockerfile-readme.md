# Dockerfile

This file builds the production image. It uses a multi-stage build: the first stage compiles the Go binary, and the second stage copies only that binary into a small distroless runtime image.

It relates directly to:

- `go.mod`, which sets the Go version expected by the build.
- `main.go`, which is compiled into `/app/ek-container-demo`.
- `.dockerignore`, which keeps dev-only files out of the Docker build context.
- `Makefile`, whose `prod-build`, `prod-run`, and `size` targets call this file.
- `.github/workflows/ci.yml`, which builds and smoke-tests this production image.
