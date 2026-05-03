# migrations

This folder contains SQL migrations. A migration is a versioned schema change that should be applied by every developer and every environment.

The current migration creates a small project/task tracker schema:

- `developers`
- `projects`
- `project_members`
- `tasks`

Add future schema changes as new numbered files, for example:

```text
002_add_task_due_dates.sql
003_create_comments.sql
```

Run all migrations with:

```sh
make migrate
```
