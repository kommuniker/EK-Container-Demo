# db

This folder contains the database material that is intentionally shared through Git.

- `migrations/` holds schema changes that define the database contract.
- `seed.sql` holds a small deterministic dataset for local demos and checks.

The important distinction is that these files are shared, but local Postgres runtime state is not. If you add rows while developing, those rows live in your local Docker volume unless you turn them into a migration or seed fixture.

Run the database setup from inside the dev container:

```sh
make migrate
make seed
```
