# seed.sql

This file inserts a small deterministic dataset for the project/task tracker migration. It creates two sample developers, one shared project, project memberships, and a few tasks.

The seed data is safe to commit because it is intentional demo data, not private production data. You and a teammate can reset or recreate it locally with `make seed`.

It relates directly to:

- `db/migrations/001_create_project_tasks.sql`, which must be applied before this file.
- `Makefile`, whose `make seed` target runs this file.
- `README.md`, which explains how seed data differs from local runtime data.
