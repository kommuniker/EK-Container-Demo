# Frequently Asked Questions

This file keeps the root README focused on the main tutorial path. Read these sections when you want the longer explanation behind a specific setup choice.

## How do I log in to an AI client that runs inside the container?

Claude Code, Codex, and Gemini CLI are installed in the devcontainer image. Run `claude`, `codex`, or `gemini` from a terminal inside the dev container, and the CLI prints a URL. The container is *not* a different network: VS Code forwards the OAuth callback port back to your host browser automatically, so the "click this link, log in, get redirected back" flow works without extra setup. Open the URL in your host browser, authorize, and the CLI on the other side picks up the callback.

If the terminal says `claude: command not found`, you are probably inside a container created before `.devcontainer/Dockerfile` started installing the CLIs. Rebuild the dev container, then open a new terminal.

The reason your login survives a container rebuild is the three named volumes in `devcontainer.json`:

```json
"mounts": [
  "source=claude-config-${devcontainerId},target=/home/vscode/.claude,type=volume",
  "source=codex-config-${devcontainerId},target=/home/vscode/.codex,type=volume",
  "source=gemini-config-${devcontainerId},target=/home/vscode/.gemini,type=volume"
]
```

Each CLI writes its tokens into one of those directories, and the volume is owned by Docker, not by the container. Destroying and rebuilding the container keeps the auth. The volumes are scoped to this devcontainer ID, so cloning the repo into a different folder creates a new login scope.

## Where does the source code actually live? Local disk, container, or GitHub?

All three, but they are not three copies. They are three views of one thing.

- **Local disk** is the source of truth. The directory on your laptop (`~/Repos/EK-Container-Demo`) is where every file physically exists.
- **The dev container** does not contain a copy of your code. It bind-mounts the host directory at `/workspace`. An edit you make in VS Code is written to your host filesystem, and the container sees it the same instant. When you stop or delete the container, the code stays on disk untouched. The container is a disposable toolbox that wraps your files; it is not a place where your files live.
- **GitHub** is a remote backup and collaboration point. `git push` from inside the container sends commits over the network to GitHub. `git pull` brings them back. GitHub never sees your dev container.

The mental model: your code lives on the host. The container is a Linux machine that happens to be looking at the same folder.

## How do professionals solve Postgres data persistence and shared dev data?

Professional teams usually avoid shipping SQL dumps in the repo, and they do not expect two developers to have identical local Postgres state. Instead, three things go in the repo, and one thing usually does not:

1. **Schema as migrations.** Tools like [`golang-migrate`](https://github.com/golang-migrate/migrate), [`atlas`](https://atlasgo.io/), [`sqlc`](https://sqlc.dev/), or [`goose`](https://github.com/pressly/goose) keep the database schema as numbered SQL files in `db/migrations/`. Every developer gets the same schema by pulling code and running migrations.
2. **Seed data as code or fixtures.** A small, hand-curated dataset that exercises interesting cases can be committed as `db/seed.sql` or Go code. Run it with a target such as `make seed`, or automatically during setup.
3. **Realistic anonymized data, not in the repo.** Teams that need realistic volume often keep anonymized snapshots in object storage with restricted access. A script such as `make restore-anon` pulls it down on demand. Real customer data should not enter a local laptop casually.
4. **Branch databases.** Some Postgres-as-a-service products, including Neon and Supabase branches, let each PR or developer get an ephemeral database branched off a shared one. The repo stores the migration code and connection pattern, not the private data.

Avoid committing a `pg_dump` of production. It is slow to clone, it leaks data if mishandled, and it goes stale quickly.

This repo includes the small version of that pattern: `db/migrations/001_create_project_tasks.sql` defines the shared schema, and `db/seed.sql` provides a deterministic demo dataset. Run `make migrate` and `make seed` inside the dev container.

## How do I add a Go dependency, and does the module cache survive a rebuild?

Inside the dev container:

```sh
go get github.com/some/package
go mod tidy
```

`go.mod` and a new `go.sum` are written to your host because `/workspace` is bind-mounted. You will then need to uncomment the `COPY go.sum ./` line in `Dockerfile` so the production build sees it.

The Go module cache lives at `/go/pkg/mod` inside the container's writable layer. Today this repo does **not** mount a volume there, so every container rebuild re-downloads modules. For a tiny repo with no third-party dependencies this is fine. If the dependency list grows, add a named volume:

```json
"mounts": [
  "source=go-mod-cache-${devcontainerId},target=/go/pkg/mod,type=volume"
]
```

That omission is deliberate: rebuilding and losing caches makes the bind-mount-vs-volume distinction visible.

## Can I run `docker build` for the prod image from inside the dev container?

Not with the current setup. The dev container does not have the host's Docker socket mounted, so `docker` commands inside fail with "Cannot connect to the Docker daemon." This is intentional. Mounting `/var/run/docker.sock` into the container effectively gives the container root-level control over the host Docker daemon, which is a real security trade-off.

Two safe options:

1. **Build from a host terminal.** Open a terminal outside VS Code's dev container session, `cd` to the repo, and run `docker build -t ek-container-demo:prod .`. Same files, same Dockerfile, no socket sharing.
2. **Let CI build it.** GitHub Actions runs on a runner that has Docker, builds the production image on every push, and can push it to a registry. Local `docker build` is a sanity check, not a release path.

If you really want `docker` inside the dev container, look up "docker-outside-of-docker" or the `ghcr.io/devcontainers/features/docker-in-docker` feature, then decide whether that trust model is acceptable for your project.

## How do I deploy the prod image somewhere real?

The image is a plain OCI image, so any container host will run it. The common flow is:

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

Teams usually let CI do this so every deployed image is traceable back to a commit, built in a clean environment, and produced the same way every time.

Then pick a runtime:

- **Fly.io**: `fly launch` once, `fly deploy` thereafter. Useful for tiny always-on services.
- **Google Cloud Run**: `gcloud run deploy ek-container-demo --image ghcr.io/your-user/ek-container-demo:1.0.0 --port 8080`. Scales to zero, pay per request.
- **DigitalOcean App Platform**: point it at the image in the registry through the UI.
- **Kubernetes**: apply a Deployment and Service. Overkill for one service, but worth seeing once.

The point of building a small, self-contained image is that you do not have to think about the runtime until later. The same `ek-container-demo:prod` runs everywhere.

## What if I don't use VS Code? Can I still use this repo?

Yes. The dev container spec is editor-agnostic.

**`devcontainer` CLI**:

```sh
npm install -g @devcontainers/cli
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . bash
```

You then have a shell inside the same workspace VS Code would have built. Use any editor you like over SSH, SFTP, or a terminal editor.

**JetBrains GoLand**:

GoLand has native dev container support. Use "New from Dev Container" and point it at this repo.

**Plain Docker Compose**:

```sh
docker compose -f .devcontainer/docker-compose.yml up -d
docker compose -f .devcontainer/docker-compose.yml exec workspace bash
```

The Go, Postgres, Caddy, Node/npm, `psql`, Claude Code, Codex, and Gemini CLI stack works because Compose builds `.devcontainer/Dockerfile`. Plain Docker Compose still does not run `postCreateCommand`, so it will not chown the auth volumes the same way devcontainer tooling does. Use VS Code, GoLand, or the `devcontainer` CLI when you want the full editor-integrated dev environment.
