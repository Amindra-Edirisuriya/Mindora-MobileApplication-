-- Mindora PostgreSQL schema
--
-- Shared by both backends:
--   backend/        (Node.js)  -> users           (register / login)
--   kotlin-server/  (Kotlin)   -> tasks, focus_sessions, user_settings
--
-- Safe to run more than once: every statement uses IF NOT EXISTS,
-- so an existing users table created by the Node.js backend is kept as it is.
--
-- Run with:
--   psql -U <db_user> -d <db_name> -f database/schema.sql

-- Accounts (used by the Node.js auth backend)
CREATE TABLE IF NOT EXISTS users (
    id            SERIAL PRIMARY KEY,
    full_name     VARCHAR(120) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash TEXT         NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Tasks (S03 Tasks, S02 Dashboard)
CREATE TABLE IF NOT EXISTS tasks (
    id               SERIAL PRIMARY KEY,
    user_id          INTEGER      NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    title            VARCHAR(200) NOT NULL,
    priority         VARCHAR(10)  NOT NULL DEFAULT 'medium'
                     CHECK (priority IN ('high', 'medium', 'low')),
    due_at           TIMESTAMPTZ,
    planned_sessions INTEGER      NOT NULL DEFAULT 1
                     CHECK (planned_sessions BETWEEN 1 AND 20),
    is_done          BOOLEAN      NOT NULL DEFAULT FALSE,
    completed_at     TIMESTAMPTZ,
    created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tasks_user_due ON tasks (user_id, is_done, due_at);

-- Completed focus sessions (S04 Focus, S09 Productivity)
CREATE TABLE IF NOT EXISTS focus_sessions (
    id               SERIAL PRIMARY KEY,
    user_id          INTEGER     NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    task_id          INTEGER     REFERENCES tasks (id) ON DELETE SET NULL,
    mode             VARCHAR(12) NOT NULL CHECK (mode IN ('pomodoro', 'stopwatch')),
    duration_seconds INTEGER     NOT NULL CHECK (duration_seconds > 0),
    started_at       TIMESTAMPTZ NOT NULL,
    ended_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sessions_user_started ON focus_sessions (user_id, started_at);

-- Per-user preferences (S10 Profile / Settings)
CREATE TABLE IF NOT EXISTS user_settings (
    user_id       INTEGER     PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    focus_minutes INTEGER     NOT NULL DEFAULT 25 CHECK (focus_minutes BETWEEN 5 AND 120),
    break_minutes INTEGER     NOT NULL DEFAULT 5  CHECK (break_minutes BETWEEN 1 AND 60),
    reminders     BOOLEAN     NOT NULL DEFAULT TRUE,
    dark_mode     BOOLEAN     NOT NULL DEFAULT FALSE,
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
