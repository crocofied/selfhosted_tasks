# Task App

A self-hosted task management app with a Bun.js backend and Flutter frontend.

## Architecture

```
selfhosted_tasks/
├── backend/    # Bun.js REST API + SQLite
└── frontend/   # Flutter app (web + Android)
```

### Backend (Bun.js)

REST API with SQLite storage. No authentication — single user.

**Endpoints:**

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/lists` | Get all task lists |
| POST | `/api/lists` | Create list |
| PUT | `/api/lists/:id` | Rename list |
| DELETE | `/api/lists/:id` | Delete list + tasks |
| POST | `/api/lists/reorder` | Reorder lists |
| GET | `/api/lists/:id/tasks` | Get tasks for a list |
| POST | `/api/lists/:id/tasks` | Create task |
| PUT | `/api/lists/:id/tasks/:tid` | Update task |
| DELETE | `/api/lists/:id/tasks/:tid` | Delete task |
| POST | `/api/lists/:id/tasks/reorder` | Reorder tasks |
| GET | `/api/sync` | Full snapshot |
| POST | `/api/sync` | Bulk upsert + return server state |

### Frontend (Flutter)

- **Web**: Live sync — every action calls the API immediately
- **Android**: Offline-first — all edits are stored locally in SQLite, sync to server on demand via the Sync button

## Setup

### Backend

```bash
cd backend
bun install
bun run dev       # development with hot reload
bun run start     # production
```

Default port: `3000`. Override with `PORT=8080 bun run start`.
CORS origin can be set with `CORS_ORIGIN=https://your-domain.com`.

### Flutter (Web)

```bash
cd frontend

# Development (API on localhost:3000)
flutter run -d chrome

# Build for production (set your API URL)
flutter build web --dart-define=API_URL=https://your-api.example.com

# Serve the build
cd build/web && python3 -m http.server 8080
```

### Flutter (Android)

```bash
cd frontend

# Development (API on your local network, e.g. 192.168.1.x:3000)
flutter run --dart-define=API_URL=http://192.168.1.x:3000

# Build release APK
flutter build apk --dart-define=API_URL=https://your-api.example.com
```

> **Note:** The `android/local.properties` file must be created by the Flutter SDK
> (auto-generated when you run `flutter pub get` or `flutter run`).

## Features

- **Task Lists**: Create, rename, delete, reorder via drag & drop
- **Tasks**: Add tasks to any list, check/uncheck, reorder via drag & drop
- **Descriptions**: Tap any task to edit its title and add a description
- **Progress indicator**: Per-list completion ring on the home screen
- **Web**: Always live — changes persist to the server instantly
- **Android**: Work offline, then tap the Sync button (↻) in the app bar to push all local changes to the server and pull the latest server state
