# EK Container Demo

A teaching repo: one Go HTTP server, two very different containers.

- The **dev container** is ~1.6 GB and has everything you need to write code: Go toolchain, Postgres client, Caddy, and AI helpers (Claude Code, Codex, Gemini).
- The **production image** is ~10 MB and has nothing but the binary. No shell, no package manager, no AI tools.

The lesson: dev and prod do not want the same things. Treating them as one image gives you a fat, slow, vulnerable runtime *and* a brittle development setup. Treating them as two gives you a comfortable place to write code and a tiny, hardened place to run it.

## Why dev containers at all?

- "Works on my machine" is not a deployment strategy.
- Every student gets the same Go version, same Postgres, same Caddy.
- Onboarding is `code .` and "Reopen in Container".
- The container definition is committed to the repo, so the environment is versioned alongside the code.

## Why a multi-stage build?

The compiler, module cache, and source tree are needed to *produce* the binary. None of them are needed to *run* it. A multi-stage build does the heavy lifting in a "build" image and copies only the finished binary into a stripped-down "runtime" image. The result is small, focused, and a lot harder to attack.

## Why a tiny prod image?

- **Attack surface.** No shell means no `docker exec ... sh` for an attacker who pops your container.
- **Pull speed.** A 10 MB image pulls in about a second on a CI runner; a 2 GB image takes minutes.
- **Cost.** Registry storage, egress, and serverless cold-start latency all scale with image size.
- **Honesty.** If you cannot `exec sh` into prod, you are forced to build proper logging, metrics, and health checks. That is good.

## Why no AI CLIs in prod?

The dev container has Claude Code, Codex, and Gemini CLI — they help you write the code. None of them belong on a server that is serving HTTP traffic. They have credentials, they call out to LLM APIs, they have shells. Keep them on the dev side of the build.

## Size comparison

| Image | Approx size |
|---|---|
| `mcr.microsoft.com/devcontainers/go:1-bookworm` | ~1.2 GB |
| dev container after AI CLIs installed | ~1.6 GB |
| `golang:1.23-bookworm` (build stage only) | ~840 MB |
| `gcr.io/distroless/static-debian12:nonroot` (base) | ~2 MB |
| **final prod image** | **~10 MB** |

Run `docker images` after building to see the real numbers on your machine.

## The dev flow

```mermaid
flowchart TB
    Dev([Developer])

    subgraph Host[Host machine]
      Code[(Source code on disk)]
      VSCode[VS Code]
      DD[Docker Desktop]
    end

    subgraph DevC["Dev container ~1.6 GB"]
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
    CD -- ":80 → :8080" --> WS

    Code -- git push --> Repo
    Repo --> CI
    CI -- docker build --> Img
    Img -- deploy --> Run
```

What the arrows are saying:

- **Source code lives on your laptop**, in your normal repo directory. The dev container does not contain a copy — it bind-mounts the directory into `/workspace`, so an edit in VS Code is the same edit on disk.
- **VS Code on the host** drives everything. "Reopen in Container" tells Docker Desktop to start the dev container and connects VS Code's UI to a server running inside it.
- **Inside the dev container**, the workspace service has the Go toolchain and the three AI CLIs. Postgres and Caddy run as sibling services on the same Docker network.
- **Git** runs inside the container but pushes through the container's network out to GitHub. Your commits land in the repo on disk *and* on GitHub.
- **CI on GitHub** runs `docker build` against the same `Dockerfile` you'd run locally and produces the small prod image. That image is what gets deployed — never the dev container.

When two developers work on the same codebase, each one has a separate local clone on their own laptop and a separate dev container wrapped around that clone. They do **not** share the same running container, Postgres volume, or auth volumes. GitHub is the meeting point for **code**: developer 1 commits and pushes, developer 2 pulls those commits, and both containers see the updated files because each container bind-mounts its own local checkout. If both developers edit the same lines, Git reports a merge conflict in the repo just like it would without containers; the container only standardizes the tools around the code, not the collaboration rules.

Application **data** is different from code. If developer 1 runs the app locally and creates users, orders, posts, or any other records, that data is written into developer 1's local Postgres volume. Developer 2 will not see it by pulling from GitHub, because Git tracks files in the repo, not database rows inside another developer's Docker volume. Developer 2 has their own Postgres volume with their own local data.

Professional teams solve that separation deliberately:

1. **Migrations are shared in Git.** The database structure lives in files such as `db/migrations/001_create_users.sql`. Everyone gets the same tables and columns by pulling code and running migrations.
2. **Small seed datasets are shared in Git.** Demo users, sample products, test fixtures, and edge cases live in seed files or seed code. A command like `make seed` recreates predictable local data for every developer.
3. **Generated local data stays local.** Data created while clicking around in developer 1's local app is usually disposable. It helps developer 1 debug, but it is not automatically shared.
4. **Large realistic data is restored from a controlled source.** Teams that need realistic volume use anonymized snapshots from object storage or a managed database branch. The repo contains the restore script, not the private data itself.
5. **Shared staging data lives in a shared environment.** If two developers need to inspect the exact same records, they use a staging server or a shared preview environment, not one developer's laptop database.

The short version: GitHub shares code, migrations, and intentional seed data. Local containers hold private runtime state. Shared runtime data belongs in staging, anonymized snapshots, or database branches.

## How to use this repo

### Develop

1. Install Docker Desktop (or OrbStack) and VS Code with the **Dev Containers** extension on the host.
2. `code /path/to/this/repo`
3. Command Palette → "Dev Containers: Reopen in Container".
4. First build takes a few minutes; subsequent opens are cached.
5. In the dev container terminal: `go run .` (or `make run`).
6. Browse to <http://localhost:8080> (direct) or <http://localhost> (via Caddy reverse proxy).

The dev container also brings up Postgres on `:5432` (`dev` / `dev` / database `dev`) so you can practise wiring a database in.

### Build the production image

From the repo root, on your host:

```sh
make prod-build      # docker build -t ek-container-demo:prod .
make size            # see how small it is
make prod-run        # run it on :8080
curl http://localhost:8080/
curl http://localhost:8080/health
```

### Compare the sizes yourself

```sh
docker images mcr.microsoft.com/devcontainers/go
docker images ek-container-demo
```

## Frequently asked questions

### How do I log in to an AI client that runs inside the container?

You run the CLI from a terminal inside the dev container — `claude`, `codex`, or `gemini` — and it prints a URL. The container is *not* a different network: VS Code forwards the OAuth callback port back to your host browser automatically, so the "click this link, log in, get redirected back" flow Just Works. Open the URL in your host browser, authorize, and the CLI on the other side picks up the callback.

The reason your login survives a container rebuild is the three named volumes in `devcontainer.json`:

```json
"mounts": [
  "source=claude-config-${devcontainerId},target=/home/vscode/.claude,type=volume",
  "source=codex-config-${devcontainerId},target=/home/vscode/.codex,type=volume",
  "source=gemini-config-${devcontainerId},target=/home/vscode/.gemini,type=volume"
]
```

Each CLI writes its tokens into one of those directories, and the volume is owned by Docker, not by the container — so destroying and rebuilding the container keeps the auth. Log in once, edit code forever. (Caveat: the volumes are scoped to *this* devcontainer ID; clone the repo into a different folder and you log in again.)

### Where does the source code actually live? Local disk, container, or GitHub?

All three, but they are not three copies — they are three views of one thing.

- **Local disk** is the source of truth. The directory on your laptop (`~/Repos/EK-Container-Demo`) is where every file physically exists.
- **The dev container** does not contain a copy of your code. It *bind-mounts* the host directory at `/workspace`. An edit you make in VS Code is written to your host filesystem, and the container sees it the same instant — there is no "sync." When you stop or delete the container, the code stays on disk untouched. The container is a disposable toolbox that wraps your files; it is not a place where your files live.
- **GitHub** is a remote backup and a collaboration point. `git push` from inside the container sends commits over the network to GitHub. `git pull` brings them back. GitHub never sees your dev container.

The mental model: your code lives on the host. The container is a Linux machine that happens to be looking at the same folder.

### How do professionals solve Postgres data persistence and shared dev data?

The honest answer is: nobody ships a SQL dump in the repo, and nobody expects two developers to have identical Postgres state. Instead, three things go in the repo, and one thing usually does not:

1. **Schema as migrations.** Tools like [`golang-migrate`](https://github.com/golang-migrate/migrate), [`atlas`](https://atlasgo.io/), [`sqlc`](https://sqlc.dev/), or [`goose`](https://github.com/pressly/goose) keep the database schema as numbered SQL files in `db/migrations/`. The dev container runs them on startup. Every developer ends up with an identical schema.
2. **Seed data as code or fixtures.** A small, hand-curated dataset that exercises the interesting cases (a user with no orders, a user with 100 orders, an expired session, etc.) committed as `db/seed.sql` or as Go code. Run by a `make seed` target, or automatically in `postCreateCommand`.
3. **Realistic anonymized data, *not* in the repo.** For teams that need volume, an anonymized prod dump lives in object storage (S3, GCS) with restricted access. A script `make restore-anon` pulls it down on demand. Real customer data never enters anyone's laptop.
4. **Or, branch databases.** Newer Postgres-as-a-service products (Neon, Supabase branches, Tembo) let each PR or each developer get their own ephemeral database branched off a shared one. The repo just stores a connection string template.

What you should *never* do: commit a `pg_dump` of production. It is slow to clone, it leaks secrets, and it goes stale the day you commit it.

For this teaching repo, the simplest upgrade is to add a `db/migrations/` directory and a line in `postCreateCommand` that runs them — that's a good follow-on exercise.

### How do I add a Go dependency, and does the module cache survive a rebuild?

Inside the dev container:

```sh
go get github.com/some/package
go mod tidy
```

`go.mod` and a new `go.sum` are written to your host (because `/workspace` is bind-mounted). You will then need to uncomment the `COPY go.sum ./` line in `Dockerfile` so the prod build sees it.

The Go module cache lives at `/go/pkg/mod` *inside the container*, in the container's writable layer. Today this repo does **not** mount a volume there, so every container rebuild re-downloads modules. For a class with one dependency this is fine. If the dependency list grows, add a named volume:

```json
"mounts": [
  "source=go-mod-cache-${devcontainerId},target=/go/pkg/mod,type=volume"
]
```

That's a deliberate omission — keeping the dev container "rebuild and lose your caches" makes the bind-mount-vs-volume distinction visible.

### Can I run `docker build` for the prod image from inside the dev container?

Not with the current setup. The dev container does not have the host's Docker socket mounted, so `docker` commands inside fail with "Cannot connect to the Docker daemon." This is intentional — mounting `/var/run/docker.sock` into the container effectively gives the container root on the host, which is a real security trade-off worth understanding before you do it.

Two safe options:

1. **Build from a host terminal.** Open a terminal *outside* VS Code's dev container session, `cd` to the repo, and `docker build -t ek-container-demo:prod .`. Same files, same Dockerfile, no socket sharing.
2. **Let CI build it.** GitHub Actions runs on a runner that has Docker, builds the prod image on every push, and pushes it to a registry. This is what teams actually do — local `docker build` is a sanity check, not a release path.

If you really want `docker` inside the dev container, look up "docker-outside-of-docker" or the `ghcr.io/devcontainers/features/docker-in-docker` feature — but understand the trust model first.

### How do I deploy the prod image somewhere real?

The image is a plain OCI image, so any container host will run it. The most common professional flow is:

1. A developer pushes code to GitHub.
2. GitHub Actions checks out the repo and runs the tests.
3. GitHub Actions runs `docker build` using this repo's `Dockerfile`.
4. The workflow tags the image, usually with the commit SHA and sometimes also a release tag such as `1.0.0`.
5. The workflow pushes the image to a container registry such as GitHub Container Registry, Docker Hub, AWS ECR, Google Artifact Registry, or DigitalOcean Container Registry.
6. The production runtime pulls that image from the registry and runs it.

So the artifact that moves toward production is not your local dev container and not a zip of the source code. It is an immutable image in a registry, for example:

```text
ghcr.io/your-user/ek-container-demo:main-a1b2c3d
ghcr.io/your-user/ek-container-demo:1.0.0
```

You can still build and push manually while learning:

```sh
docker build -t ek-container-demo:prod .
docker tag ek-container-demo:prod ghcr.io/your-user/ek-container-demo:1.0.0
docker push ghcr.io/your-user/ek-container-demo:1.0.0
```

But teams usually let CI do this so every deployed image is traceable back to a commit, built in a clean environment, and produced the same way every time.

Then pick a runtime:

- **Fly.io** — `fly launch` once, `fly deploy` thereafter. Cheapest for "always on" tiny services.
- **Google Cloud Run** — `gcloud run deploy ek-container-demo --image ghcr.io/your-user/ek-container-demo:1.0.0 --port 8080`. Scales to zero, pay per request.
- **DigitalOcean App Platform** — point it at the image in the registry through the UI.
- **Kubernetes** — `kubectl apply` a Deployment + Service. Overkill for one service, but worth seeing once.

The point of building a small, self-contained image is that you do not have to think about which one of these you picked until later. The same `ek-container-demo:prod` runs everywhere.

### What if I don't use VS Code — can I still use this repo?

Yes. The dev container spec is editor-agnostic.

- **`devcontainer` CLI** (Microsoft's official CLI):
  ```sh
  npm install -g @devcontainers/cli
  devcontainer up --workspace-folder .
  devcontainer exec --workspace-folder . bash
  ```
  You then have a shell inside the same workspace VS Code would have built. Use any editor you like over SSH / SFTP / Neovim remote.
- **JetBrains GoLand** has native dev container support: "New from Dev Container" → point at this repo.
- **Plain `docker compose`** as a fallback:
  ```sh
  docker compose -f .devcontainer/docker-compose.yml up -d
  docker compose -f .devcontainer/docker-compose.yml exec workspace bash
  ```
  You will not get the AI CLIs auto-installed (that lives in `postCreateCommand`, which only the devcontainer tooling runs), but the Go + Postgres + Caddy stack works.

## Bill of Materials

### Base images (pinned tags and digests)

| Image | Used for |
|---|---|
| `docker/dockerfile:1.7@sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e` | Dockerfile frontend |
| `mcr.microsoft.com/devcontainers/go:1-bookworm@sha256:80694b9e519d41822772c5e4b2f7903343f7591ca5db064613ec7e53b855dc31` | dev container workspace |
| `postgres:17@sha256:5b96f1a16bd9768b060dd2ffe55cb6225c4d9ef4d214a8b21eb08134869a97e4` | dev database |
| `caddy:2@sha256:25cdc846626b62d05f6b633b9b40c2c9f6ef89b515dc76133cefd920f7dbe562` | dev reverse proxy |
| `golang:1.23-bookworm@sha256:167053a2bb901972bf2c1611f8f52c44d5fe7e762e5cab213708d82c421614db` | prod build stage |
| `gcr.io/distroless/static-debian12:nonroot@sha256:a9329520abc449e3b14d5bc3a6ffae065bdde0f02667fa10880c49b35c109fd1` | prod runtime |

The human-readable tags show intent; the digests make rebuilds deterministic. Refresh these digests on a schedule so base image security updates are adopted deliberately.

### VS Code extensions (installed automatically by the dev container)

- `golang.go` — Go language support
- `ms-azuretools.vscode-docker` — Dockerfile and image management
- `ms-azuretools.vscode-containers` — Compose and dev container support
- `redhat.vscode-yaml` — schema-aware YAML
- `tamasfe.even-better-toml` — TOML support
- `EditorConfig.EditorConfig` — consistent whitespace
- `anthropic.claude-code` — in-IDE panel for Claude Code

The "Dev Containers" extension itself lives on the **host** VS Code, not inside the dev container.

### CLIs installed via npm in the dev container

- `@anthropic-ai/claude-code@2.1.126`
- `@openai/codex@0.128.0`
- `@google/gemini-cli@0.40.1`

### Go module dependencies

Standard library only (`context`, `errors`, `fmt`, `log`, `net/http`, `os`, `os/signal`, `syscall`, `time`).
