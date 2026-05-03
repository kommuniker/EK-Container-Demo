-- Small deterministic dataset for local demos and exercises.
-- The rows are shared intentionally; any extra rows you create stay local.

INSERT INTO developers (github_username, display_name)
VALUES
    ('dev-ava', 'Ava Student'),
    ('dev-noah', 'Noah Student')
ON CONFLICT (github_username) DO UPDATE
SET display_name = EXCLUDED.display_name;

INSERT INTO projects (slug, title, description)
VALUES (
    'container-demo',
    'Container Demo Assignment',
    'A shared demo project used to discuss dev containers, migrations, and local data.'
)
ON CONFLICT (slug) DO UPDATE
SET
    title = EXCLUDED.title,
    description = EXCLUDED.description;

INSERT INTO project_members (project_id, developer_id, role)
SELECT p.id, d.id, member.role
FROM projects p
JOIN (
    VALUES
        ('dev-ava', 'owner'),
        ('dev-noah', 'contributor')
) AS member(github_username, role) ON true
JOIN developers d ON d.github_username = member.github_username
WHERE p.slug = 'container-demo'
ON CONFLICT (project_id, developer_id) DO UPDATE
SET role = EXCLUDED.role;

INSERT INTO tasks (project_id, title, description, status, assigned_to, created_by)
SELECT
    p.id,
    task.title,
    task.description,
    task.status,
    assigned.id,
    creator.id
FROM projects p
JOIN (
    VALUES
        (
            'Write the health endpoint',
            'Noah adds a /health endpoint so the production image can be smoke tested.',
            'done',
            'dev-noah',
            'dev-ava'
        ),
        (
            'Document the migration flow',
            'Ava explains why schema changes belong in Git while local rows stay local.',
            'doing',
            'dev-ava',
            'dev-noah'
        ),
        (
            'Review the Dockerfile',
            'Both developers check that the production image only receives the compiled binary.',
            'todo',
            'dev-ava',
            'dev-ava'
        )
) AS task(title, description, status, assigned_username, creator_username) ON true
JOIN developers assigned ON assigned.github_username = task.assigned_username
JOIN developers creator ON creator.github_username = task.creator_username
WHERE p.slug = 'container-demo'
ON CONFLICT (project_id, title) DO UPDATE
SET
    description = EXCLUDED.description,
    status = EXCLUDED.status,
    assigned_to = EXCLUDED.assigned_to,
    created_by = EXCLUDED.created_by,
    updated_at = now();
