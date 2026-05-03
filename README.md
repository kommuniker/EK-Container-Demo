# EK Container Demo

A hands-on walkthrough: one Go HTTP server, two very different containers.

- The **dev container** is ~1.6 GB and comfortable. It has the Go toolchain, Node/npm for dev CLIs, Postgres client, Caddy, Claude Code, Codex, and Gemini CLI.
- The **production image** is ~10 MB and has nothing but the binary. No shell, no package manager, no AI tools.

The lesson: dev and prod do not want the same things. Treating them as one image gives you a fat, slow, vulnerable runtime *and* a brittle development setup. Treating them as two gives you a comfortable place to write code and a tiny, hardened place to run it.

## What you'll learn

- How a devcontainer differs from a normal Docker container you start yourself.
- Why production images are usually built with multi-stage Dockerfiles.
- How migrations and seed data let two developers share database structure without sharing local runtime state.

## Contents

- [What you'll learn](#what-youll-learn)
- [Quick start](#quick-start)
- [File map](#file-map)
- [Why dev containers at all?](#why-dev-containers-at-all)
- [Why a multi-stage build?](#why-a-multi-stage-build)
- [Why a tiny prod image?](#why-a-tiny-prod-image)
- [Why no AI CLIs in prod?](#why-no-ai-clis-in-prod)
- [Size comparison](#size-comparison)
- [How the pieces fit together](#how-the-pieces-fit-together)
- [Detailed walkthroughs](#detailed-walkthroughs)
- [More questions](#more-questions)
- [Bill of Materials](#bill-of-materials)

## Quick start

Steps 1-2 happen on the host. Steps 3-5 run **inside the dev container terminal** (VS Code opens one for you after step 2). Step 6 switches back to a **host terminal** because the dev container intentionally does not have access to the host Docker daemon. The longer explanation is in [the FAQ](docs/faq.md#can-i-run-docker-build-for-the-prod-image-from-inside-the-dev-container).

1. Install Docker Desktop (or OrbStack) and VS Code with the **Dev Containers** extension.
2. Open this repo in VS Code and run "Dev Containers: Reopen in Container". First build takes a few minutes; subsequent opens are cached.
3. *(in dev container)* `make check`
4. Browse to <http://localhost:8080> (direct) or <http://localhost:8081/app/> (via the Caddy reverse proxy). The dev container starts the Go app automatically with `make dev-start`. <http://localhost:8081/> only confirms that Caddy itself is running.
5. *(in dev container, second terminal)* `make migrate` and `make seed` load the shared demo schema into local Postgres. `DATABASE_URL` is already set inside the container.
6. *(host terminal)* `make prod-build`, `make size`, and `make prod-run` to compare the production image. From a second host terminal: `curl http://localhost:8080/` and `curl http://localhost:8080/health` while `make prod-run` is running.

Claude Code, Codex, and Gemini CLI are baked into the devcontainer image. If you need to reinstall or update those CLIs inside the container, run `make install-ai-tools`. They are deliberately kept out of the production image.

If an existing container still says `claude: command not found`, rebuild the dev container so Docker uses the new `.devcontainer/Dockerfile`.

Expected checkpoints:

- `make check` ends with `ok github.com/kommuniker/EK-Container-Demo`.
- `curl http://localhost:8080/health` returns `{"status":"ok"}`.
- The database query in the walkthrough shows three seeded tasks.

## File map

| Path | Purpose |
|---|---|
| `main.go` | The small Go HTTP server used by the demo. |
| `main_test.go` | Route tests for `/`, `/health`, missing paths, and method handling. |
| `Dockerfile` | Multi-stage production image build. |
| `.devcontainer/Dockerfile` | Development workspace image with Go, Node/npm, `psql`, Claude Code, Codex, and Gemini CLI. |
| `.devcontainer/` | Editor-aware development environment: workspace, Postgres, and Caddy. |
| `db/migrations/` | Shared database schema changes committed to Git. |
| `db/seed.sql` | Small deterministic demo dataset. |
| `Makefile` | Common run, test, migrate, seed, build, and size commands. |
| `.github/workflows/ci.yml` | CI checks, production image build, and smoke test. |
| `docs/faq.md` | Longer explanations that would slow down the main tutorial. |

## Why dev containers at all?

- "Works on my machine" is not a deployment strategy.
- Everyone gets the same Go version, same Postgres, same Caddy.
- Onboarding is `code .` and "Reopen in Container".
- The container definition is committed to the repo, so the environment is versioned alongside the code.

The important difference is where the development session lives.

In a normal Docker setup:

- Your editor runs on your host.
- The container runs separately.
- You may edit files on the host and run commands in the container.
- You manually keep editor tooling, terminals, ports, and paths aligned.

In a devcontainer setup:

- Your editor UI still runs on your host.
- The editor backend, terminal, language server, debugger, Go tools, linters, and extensions run inside the container.
- The repo is bind-mounted into the container.
- When you open a terminal in VS Code, it is already inside the correct container.
- Everyone using the repo gets the same tool versions and setup.

## Why a multi-stage build?

The compiler, module cache, and source tree are needed to *produce* the binary. None of them are needed to *run* it. A multi-stage build does the heavy lifting in a "build" image and copies only the finished binary into a stripped-down "runtime" image. The result is small, focused, and a lot harder to attack.

## Why a tiny prod image?

- **Attack surface.** No shell means no `docker exec ... sh` for an attacker who pops your container.
- **Pull speed.** A 10 MB image pulls in about a second on a CI runner; a 2 GB image takes minutes.
- **Cost.** Registry storage, egress, and serverless cold-start latency all scale with image size.
- **Honesty.** If you cannot `exec sh` into prod, you are forced to build proper logging, metrics, and health checks. That is good.

## Why no AI CLIs in prod?

Claude Code, Codex, and Gemini CLI are useful while writing code, so the devcontainer image includes them and keeps their auth directories in Docker volumes. They do not belong on a server that is serving HTTP traffic. They have credentials, they call out to LLM APIs, and they have shell access. Keep them on the dev side of the build.

## Size comparison

| Image | Approx size |
|---|---|
| devcontainer workspace image with Go, Node, `psql`, Claude Code, Codex, and Gemini CLI | ~1.6 GB |
| `golang:1.26-bookworm` (build stage only) | ~840 MB |
| `gcr.io/distroless/static-debian12:nonroot` (base) | ~2 MB |
| **final prod image** | **~10 MB** |

Run `docker images` after building to see the real numbers on your machine.

## How the pieces fit together

```mermaid
flowchart TB
    Dev([Developer])

    subgraph Host[Host machine]
      Code[(Source code on disk)]
      VSCode[VS Code]
      DD[Docker Desktop]
    end

    subgraph DevC["Dev container ~1.2-1.6 GB"]
      WS["workspace<br/>Go + Claude + Codex + Gemini"]
      PG[(postgres:17)]
      CD["caddy:2"]
    end

    subgraph GH[GitHub]
      Repo[(git repo)]
      CI[GitHub Actions]
    end

    subgraph Prod["Production ~10 MB"]
      Img["ek-container-demo:prod image"]
      Run["Server / Cloud Run / Fly.io"]
    end

    Dev -- edits files --> Code
    VSCode -- Reopen in Container --> DevC
    Code -. bind mount /workspace .- WS
    DD -- runs --> DevC
    WS --> PG
    CD -- "host :8081/app → container :80 → app :8080" --> WS

    Code -- git push --> Repo
    Repo --> CI
    CI -- docker build --> Img
    Img -- deploy --> Run
```

What the arrows are saying:

- **Source code lives on your laptop**, in your normal repo directory. The dev container does not contain a copy — it bind-mounts the directory into `/workspace`, so an edit in VS Code is the same edit on disk.
- **VS Code on the host** drives everything. "Reopen in Container" tells Docker Desktop to start the dev container and connects VS Code's UI to a server running inside it.
- **Inside the dev container**, the workspace service has the Go toolchain, Node/npm, `psql`, Claude Code, Codex, and Gemini CLI. It starts the Go app automatically with `make dev-start`. Postgres and Caddy run as sibling services on the same Docker network. The AI CLIs are available in development, but they are never copied into production.
- **Git** runs inside the container but pushes through the container's network out to GitHub. Your commits land in the repo on disk *and* on GitHub.
- **CI on GitHub** runs `docker build` against the same `Dockerfile` you'd run locally and produces the small prod image. That image is what gets deployed — never the dev container.

Two developers using this repo each get their own dev container and their own Postgres volume — they do not share running services. **Code** is shared through Git; **runtime data** (rows you create while clicking around) is not. The full story — migrations, seed data, anonymized snapshots, branch databases — lives in [the FAQ](docs/faq.md#how-do-professionals-solve-postgres-data-persistence-and-shared-dev-data).

## Detailed walkthroughs

These expand on the [Quick start](#quick-start) above with more context for each step.

### Try the shared database example

The repo includes a small project/task tracker schema to show how two developers share database structure without sharing each other's local runtime data. Postgres runs as a sibling Compose service on `:5432` as user `dev`, password `dev`, database `dev`; `DATABASE_URL` is already exported for you inside the workspace container.

```sh
make migrate
make seed
psql "$DATABASE_URL" -c "select title, status from tasks order by id;"
```

Expected query output:

```text
            title            | status
-----------------------------+--------
 Write the health endpoint   | done
 Document the migration flow | doing
 Review the Dockerfile       | todo
```

The migration creates the common contract: developers, projects, memberships, and tasks. The seed file adds a tiny shared dataset for Ava and Noah working on the same repo. If you create extra rows locally, those rows stay in your Postgres volume; the shared part is the migration and seed SQL committed to Git.

### Build the production image

From the repo root, on your host:

```sh
make prod-build      # docker build -t ek-container-demo:prod .
make size            # see how small it is
make prod-run        # run it on :8080; leave this running
```

From a second host terminal:

```sh
curl http://localhost:8080/
curl http://localhost:8080/health
```

Expected responses:

```text
Hello world
{"status":"ok"}
```

### Compare the sizes yourself

```sh
docker images ek-container-demo-dev:latest
docker images ek-container-demo:prod
```

## More questions

Longer explanations live in [docs/faq.md](docs/faq.md):

- AI CLI login and persisted auth volumes.
- Where the source code lives: host, container, and GitHub.
- Postgres persistence, migrations, seed data, and shared dev data.
- Why the dev container does not mount the host Docker socket.
- How production image deployment usually works.
- How to use the repo without VS Code.

## Bill of Materials

Snapshot of pinned versions as of 2026-05-03. Refresh the digests and CLI versions on a deliberate cadence so base-image security updates land without surprise breakage.

<details>
<summary>Click to expand the full inventory of base images, extensions, and CLIs.</summary>

### Base images (pinned tags and digests)

| Image | Used for |
|---|---|
| `docker/dockerfile:1.7@sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e` | Dockerfile frontend |
| `mcr.microsoft.com/devcontainers/go:1.26-bookworm@sha256:fe5d30ee051db0b5bd7818f3861a4d60a8a5f1b937a8a0c0fe14f6dd656f962f` | dev container workspace base |
| `node:22-bookworm@sha256:9059d9d7db987b86299e052ff6630cd95e5a770336967c21110e53289a877433` | Node/npm source for dev CLI installation |
| `postgres:17@sha256:5b96f1a16bd9768b060dd2ffe55cb6225c4d9ef4d214a8b21eb08134869a97e4` | dev database |
| `caddy:2@sha256:25cdc846626b62d05f6b633b9b40c2c9f6ef89b515dc76133cefd920f7dbe562` | dev reverse proxy |
| `golang:1.26-bookworm@sha256:47ce5636e9936b2c5cbf708925578ef386b4f8872aec74a67bd13a627d242b19` | prod build stage |
| `gcr.io/distroless/static-debian12:nonroot@sha256:a9329520abc449e3b14d5bc3a6ffae065bdde0f02667fa10880c49b35c109fd1` | prod runtime |

The human-readable tags show intent; the digests make rebuilds deterministic.

### VS Code extensions (installed automatically by the dev container)

- `golang.go` — Go language support
- `ms-azuretools.vscode-docker` — Dockerfile and image management
- `ms-azuretools.vscode-containers` — Compose and dev container support
- `redhat.vscode-yaml` — schema-aware YAML
- `tamasfe.even-better-toml` — TOML support
- `EditorConfig.EditorConfig` — consistent whitespace
- `anthropic.claude-code` — in-IDE panel for Claude Code

The "Dev Containers" extension itself lives on the **host** VS Code, not inside the dev container.

### Dev CLIs installed via npm in the dev container

- `@anthropic-ai/claude-code@2.1.126`
- `@openai/codex@0.128.0`
- `@google/gemini-cli@0.40.1`

They are installed by `.devcontainer/Dockerfile` when the workspace image is built. Run `make install-ai-tools` inside the dev container if you need to reinstall them. The auth directories are kept in named Docker volumes so logins survive container rebuilds.

### Go module dependencies

Standard library only (`context`, `errors`, `fmt`, `log`, `net/http`, `os`, `os/signal`, `syscall`, `time`).

</details>
