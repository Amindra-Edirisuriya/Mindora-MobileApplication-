# Mindora database

PostgreSQL schema shared by both backends.

| Table | Used by | Screens |
|---|---|---|
| `users` | Node.js backend (`backend/`) | Login, Register |
| `tasks` | Kotlin server (`kotlin-server/`) | Tasks, Dashboard |
| `focus_sessions` | Kotlin server | Focus, Productivity, Dashboard |
| `user_settings` | Kotlin server | Profile / Settings |

## Setup

1. Create a database, for example `mindora`.
2. Apply the schema:

   ```
   psql -U <db_user> -d mindora -f database/schema.sql
   ```

The script uses `IF NOT EXISTS` everywhere, so it is safe to run again and
will not touch a `users` table that already exists.
