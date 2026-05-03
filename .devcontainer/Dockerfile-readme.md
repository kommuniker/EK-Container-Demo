# Dockerfile

This file builds the development workspace image used by `.devcontainer/docker-compose.yml`.

It starts from the Go devcontainer base image, installs the Postgres client, copies Node/npm from the official Node 22 image, and installs the dev-only AI CLIs:

- Claude Code
- Codex
- Gemini CLI

This is separate from the root `Dockerfile`, which builds the tiny production image. The production image never receives Node, npm, shell tooling, or AI CLIs.

When this file changes, rebuild the dev container. Reopening an already-created container is not enough because Docker will keep using the old image until it is rebuilt.
