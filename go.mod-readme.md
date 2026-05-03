# go.mod

This file declares the Go module name and the Go language version used by the application.

It relates directly to:

- `main.go` and `main_test.go`, which are compiled and tested as part of this module.
- `Dockerfile`, which builds the module inside a Go 1.26 build image.
- `.github/workflows/ci.yml`, where GitHub Actions reads this file to choose the Go version for tests.
