# 001_create_project_tasks.sql

This migration creates the shared schema for a small project/task tracker. It defines developers, projects, project membership, and tasks.

The point is not to build a full product. The point is to show how two developers can share database structure through Git while still having separate local Postgres data in their own Docker volumes.

It relates directly to:

- `db/seed.sql`, which inserts example rows that match this schema.
- `Makefile`, whose `make migrate` target applies this file.
- `.devcontainer/docker-compose.yml`, which provides the Postgres database.
- `README.md`, which explains the collaboration lesson.
