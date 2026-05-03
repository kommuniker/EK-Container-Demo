# Security policy

This repository is a teaching demo. The production image is intentionally
minimal (distroless, no shell) and the dev container is for local use only.
Even so, please report anything that looks like a vulnerability.

## Reporting a vulnerability

Please do **not** open a public GitHub issue for security problems.

Email: **krisitian@kristian-stoffregen.dk**

Include:

- A description of the issue and the affected file or behavior.
- Steps to reproduce, or a minimal proof of concept.
- The commit SHA you observed it on.

You can expect an acknowledgement within a few business days. Once the issue
is fixed, the commit and a short note will land on `main` and the reporter
will be credited in the commit message unless they ask to remain anonymous.

## Out of scope

- The hard-coded `dev/dev` Postgres credentials in `.devcontainer/`. These
  are local-only placeholders for the development database that never leaves
  your machine.
- Anything that requires already having shell access to the dev container.
- Vulnerabilities in third-party base images — please report those upstream.
  This repo pins images by digest and refreshes them on a deliberate cadence
  (see the Bill of Materials in the README).
