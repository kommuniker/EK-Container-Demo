# main_test.go

This file tests the HTTP routes from `main.go`.

It checks the successful root and health responses, unknown paths, method rejection, the `Allow` header, and the health endpoint content type.

It relates directly to:

- `main.go`, whose handlers are under test.
- `Makefile`, whose `test` and `check` targets run this file.
- `.github/workflows/ci.yml`, which runs the tests on pushes and pull requests.
