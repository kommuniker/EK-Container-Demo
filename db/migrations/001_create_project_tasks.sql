-- Shared schema for a small team project tracker.
-- Every developer gets the same tables by pulling this migration from Git.

CREATE TABLE IF NOT EXISTS developers (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    github_username text NOT NULL UNIQUE,
    display_name text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS projects (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    slug text NOT NULL UNIQUE,
    title text NOT NULL,
    description text NOT NULL DEFAULT '',
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS project_members (
    project_id integer NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    developer_id integer NOT NULL REFERENCES developers(id) ON DELETE CASCADE,
    role text NOT NULL CHECK (role IN ('owner', 'contributor', 'reviewer')),
    joined_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (project_id, developer_id)
);

CREATE TABLE IF NOT EXISTS tasks (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id integer NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    title text NOT NULL,
    description text NOT NULL DEFAULT '',
    status text NOT NULL DEFAULT 'todo' CHECK (status IN ('todo', 'doing', 'review', 'done')),
    assigned_to integer REFERENCES developers(id) ON DELETE SET NULL,
    created_by integer NOT NULL REFERENCES developers(id) ON DELETE RESTRICT,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (project_id, title)
);
