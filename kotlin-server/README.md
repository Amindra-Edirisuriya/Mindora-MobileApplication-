# Mindora Kotlin server

Ktor server for the Mindora app features. It runs **next to** the Node.js
backend; it does not replace it.

| Server | Folder | Port | Handles |
|---|---|---|---|
| Node.js | `backend/` | 5000 | Register, login (creates the JWT) |
| Kotlin (Ktor) | `kotlin-server/` | 8080 | Tasks, focus sessions, stats, dashboard, profile |

Both use the same PostgreSQL database and the same `JWT_SECRET`, so the
token the app gets from the Node.js login also works here.

## Setup

1. Apply the schema: see [`database/README.md`](../database/README.md).
2. Configuration is read from `backend/.env` (the Node.js file), so nothing
   extra is needed. To override a value only for this server, create
   `kotlin-server/.env`. Variables used:

   ```
   DB_HOST=localhost
   DB_PORT=5432
   DB_NAME=mindora
   DB_USER=postgres
   DB_PASSWORD=...
   JWT_SECRET=...        # must match the Node.js backend
   KOTLIN_PORT=8080      # optional
   ```

3. Run it from this folder:

   ```
   ./gradlew run          # macOS / Linux / Git Bash
   gradlew.bat run        # Windows cmd / PowerShell
   ```

   Check it with http://localhost:8080/api/health/db

## Tests

```
./gradlew test
```

Database tests run only when `MINDORA_TEST_DB_URL` is set, for example
`jdbc:postgresql://localhost:5432/mindora_test?user=postgres&password=...`
(use an empty test database with the schema applied).

## Endpoints

Every `/api/*` route except `/api/health/db` needs the header
`Authorization: Bearer <token from Node.js login>`.

| Method | Path | Purpose |
|---|---|---|
| GET | `/api/health/db` | Database check |
| GET | `/api/me` | Returns the `userId` inside the token |
| GET | `/api/tasks?filter=all\|today\|upcoming\|done&utcOffset=330` | List tasks + open/done counts |
| POST | `/api/tasks` | Create `{ title, priority, dueAt?, plannedSessions? }` |
| PATCH | `/api/tasks/{id}` | Update any of `{ title, priority, dueAt, clearDueAt, plannedSessions, isDone }` |
| DELETE | `/api/tasks/{id}` | Delete a task |
| POST | `/api/sessions` | Save a focus session `{ taskId?, mode, durationSeconds, startedAt? }` |
| GET | `/api/sessions?limit=20` | Recent sessions, newest first |
| GET | `/api/stats/weekly?utcOffset=330&weeksAgo=0` | Focus time per day (Mon–Sun), total, change vs last week, tasks done, sessions |
| GET | `/api/dashboard?utcOffset=330` | Home screen: name, focus today, due/done counts, up next, today's tasks |
| GET | `/api/profile` | Name, email and settings |
| PATCH | `/api/profile` | Change display name `{ fullName }` |
| PUT | `/api/settings` | Change any of `{ focusMinutes, breakMinutes, reminders, darkMode }` |

`utcOffset` is the phone's offset from UTC in minutes, so "today" matches the
user's clock. Dates are ISO-8601 in UTC, e.g. `2026-12-02T11:30:00Z`.
