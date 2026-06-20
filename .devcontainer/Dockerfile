# syntax=docker/dockerfile:1.7

FROM node:22-bookworm@sha256:9059d9d7db987b86299e052ff6630cd95e5a770336967c21110e53289a877433 AS node

FROM mcr.microsoft.com/devcontainers/go:2-1.26-bookworm@sha256:85fff53e863e8a1cc376085f218b48e728bffc479eb8cda561a39ff2d33e777d

COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules

RUN apt-get update \
    && apt-get install -y --no-install-recommends postgresql-client \
    && rm -rf /var/lib/apt/lists/* \
    && ln -sf ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -sf ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
    && npm install -g \
        @anthropic-ai/claude-code@2.1.126 \
        @openai/codex@0.128.0 \
        @google/gemini-cli@0.40.1 \
    && npm cache clean --force
