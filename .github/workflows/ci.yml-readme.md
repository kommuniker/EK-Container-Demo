# ci.yml

This file defines the GitHub Actions workflow for the repo. On pushes to `main` and on pull requests, it checks out the code, installs the Go version from `go.mod`, runs tests, runs `go vet`, builds the production image, and smoke-tests `/health` from that image.

It relates directly to:

- `go.mod`, which controls the Go version used by CI.
- `main_test.go`, which is run by the test step.
- `Dockerfile`, which is used to build the production image.
- `main.go`, whose `/health` endpoint is checked by the smoke test.
