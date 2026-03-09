# selfhosted_tasks

A self-hosted task management application.

- **Backend**: Bun.js REST API with SQLite
- **Frontend**: Flutter — runs as a web app in any browser, and as a native Android app (offline-first sync)

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Running with Docker (recommended)](#running-with-docker-recommended)
3. [Running without Docker (local development)](#running-without-docker-local-development)
   - [Prerequisites](#prerequisites)
   - [Backend](#backend-local)
   - [Frontend — Web](#frontend--web-local)
   - [Frontend — Android (dev)](#frontend--android-dev)
4. [Building the APK](#building-the-apk)
5. [Environment Variables Reference](#environment-variables-reference)
6. [API Reference](#api-reference)
7. [Troubleshooting](#troubleshooting)

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────┐
│                  Browser / Android                   │
│               Flutter Web / APK                      │
│  API_URL = http://<your-server>:3000                 │
└────────────────────────┬────────────────────────────┘
                         │ HTTP REST
┌────────────────────────▼────────────────────────────┐
│         Backend  (Bun.js, port 3000)                 │
│  GET/POST/PUT/DELETE  /api/lists                     │
│  GET/POST/PUT/DELETE  /api/lists/:id/tasks           │
│  GET/POST             /api/sync                      │
│                                                      │
│  SQLite  ──  tasks.db (persistent Docker volume)    │
└─────────────────────────────────────────────────────┘
```

**Web mode** — every action calls the API directly (live sync).
**Android mode** — offline-first; all edits are stored locally in SQLite, then synced manually with the server via the ↻ button.

---

## Running with Docker (recommended)

### Prerequisites

| Tool | Minimum version | Installation |
|---|---|---|
| Docker Engine | 24+ | https://docs.docker.com/engine/install/ |
| Docker Compose plugin | v2.20+ | Bundled with Docker Desktop; on Linux: `sudo apt install docker-compose-plugin` |

### Quick Start

```bash
# 1. Clone the repository
git clone <your-repo-url>
cd selfhosted_tasks

# 2. Create your environment file
cp .env.example .env
```

Open `.env` and set `API_URL` to the address **where the browser can reach the backend**:

```dotenv
# Same machine (default)
API_URL=http://localhost:3000

# Home server on LAN
API_URL=http://192.168.1.10:3000

# Public server with domain
API_URL=https://tasks-api.example.com
```

> **Important**: `API_URL` is baked into the Flutter web bundle at image build time. Changing it later requires rebuilding the frontend image (see commands below).

```bash
# 3. Build and start everything
docker compose up -d --build

# 4. Open the web app in your browser
#    Default URL: http://localhost:8080
```

### Useful Docker Commands

```bash
# View live logs from all containers
docker compose logs -f

# View only backend logs
docker compose logs -f backend

# Stop everything (data is preserved in the Docker volume)
docker compose down

# Stop and remove ALL data including the database (destructive!)
docker compose down -v

# Rebuild the frontend after changing API_URL in .env
docker compose build frontend
docker compose up -d frontend

# Rebuild everything from scratch
docker compose up -d --build --force-recreate
```

### Data Persistence

The SQLite database is stored in a Docker named volume called `db_data`. It survives container restarts and `docker compose down` (without `-v`).

```bash
# Show where the volume is stored on disk
docker volume inspect selfhosted_tasks_db_data

# Backup the database
docker run --rm \
  -v selfhosted_tasks_db_data:/data \
  -v $(pwd):/backup \
  alpine tar czf /backup/tasks-backup.tar.gz -C /data .

# Restore from backup
docker run --rm \
  -v selfhosted_tasks_db_data:/data \
  -v $(pwd):/backup \
  alpine tar xzf /backup/tasks-backup.tar.gz -C /data
```

---

## Running without Docker (local development)

### Prerequisites

#### 1. Bun (backend runtime)

Bun is a fast JavaScript/TypeScript runtime and package manager.

```bash
# Linux / macOS
curl -fsSL https://bun.sh/install | bash

# Windows (PowerShell — run as administrator)
powershell -c "irm bun.sh/install.ps1 | iex"
```

Verify: `bun --version` — requires ≥ 1.3.9

#### 2. Flutter SDK (frontend)

Flutter is required to run the web app locally and to build Android APKs.

1. Download the SDK for your OS: https://docs.flutter.dev/get-started/install
2. Extract the archive and add `flutter/bin` to your `PATH`
3. Run `flutter doctor` and resolve any reported issues

Verify: `flutter --version` — requires Flutter ≥ 3.16.0 / Dart ≥ 3.0.0

#### 3. Additional requirements for Android development / APK builds

| Requirement | Details |
|---|---|
| Android Studio | Download from https://developer.android.com/studio |
| Android SDK | Installed via Android Studio → SDK Manager |
| Android SDK Build-Tools | Version 34+ (SDK Manager → SDK Tools tab) |
| JDK 17+ | Bundled with Android Studio; or install separately via SDKMAN / Homebrew |
| USB Debugging | Enable on your Android device: Settings → Developer Options → USB Debugging |

After installing Android Studio run:

```bash
flutter doctor --android-licenses
```

to accept the required SDK licences.

---

### Backend (local)

```bash
cd backend

# Install dependencies
bun install

# Start with hot reload (recommended during development)
bun run dev

# Start without hot reload (production-like)
bun run start
```

The API is available at `http://localhost:3000`.

**Optional — create `backend/.env`** to override defaults:

```dotenv
PORT=3000
CORS_ORIGIN=*
DB_PATH=tasks.db
```

---

### Frontend — Web (local)

```bash
cd frontend

# Install Flutter packages
flutter pub get

# Run in Chrome with hot reload
flutter run -d chrome --dart-define=API_URL=http://localhost:3000

# Or run as a local web server on a custom port
flutter run -d web-server --web-port=8080 --dart-define=API_URL=http://localhost:3000
```

Open `http://localhost:8080` (or the port shown in the terminal).

---

### Frontend — Android (dev)

Connect a physical Android device via USB with **USB Debugging** enabled, or start an emulator from Android Studio.

```bash
cd frontend

# List available devices (shows connected phones and emulators)
flutter devices

# Run on a connected device
# Replace 192.168.1.x with your computer's LAN IP address
flutter run --dart-define=API_URL=http://192.168.1.x:3000

# Target a specific device
flutter run -d <device-id> --dart-define=API_URL=http://192.168.1.x:3000
```

> On a physical Android device, `localhost` points to the phone itself, not your computer.
> Always use your machine's LAN IP (e.g. `192.168.1.x`) when testing on a real device.

---

## Building the APK

### Step 1 — Create a signing keystore (one-time)

A keystore is required to sign the release APK. Debug builds work without a keystore for testing.

```bash
keytool -genkey -v \
  -keystore ~/my-release-key.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias tasks-key
```

You will be prompted for a password and personal details. Keep the `.jks` file safe — you need it for every future release.

### Step 2 — Configure signing

Create `frontend/android/key.properties` (this file is git-ignored):

```properties
storePassword=<your-keystore-password>
keyPassword=<your-key-password>
keyAlias=tasks-key
storeFile=/absolute/path/to/my-release-key.jks
```

Then open `frontend/android/app/build.gradle` and add the signing configuration inside the `android { }` block:

```groovy
// Load key.properties
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    // ... (leave existing config untouched) ...

    signingConfigs {
        release {
            keyAlias     keystoreProperties['keyAlias']
            keyPassword  keystoreProperties['keyPassword']
            storeFile    keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            // shrinkResources true  // optional: smaller APK
            // minifyEnabled true    // optional: obfuscation
        }
    }
}
```

### Step 3 — Build a debug APK (no signing needed)

```bash
cd frontend
flutter build apk --debug \
  --dart-define=API_URL=http://192.168.1.x:3000
```

Output: `frontend/build/app/outputs/flutter-apk/app-debug.apk`

### Step 4 — Build a release APK

```bash
cd frontend
flutter build apk --release \
  --dart-define=API_URL=https://your-server.example.com:3000
```

Output: `frontend/build/app/outputs/flutter-apk/app-release.apk`

### Step 5 — Build split APKs (smaller, per-architecture)

```bash
flutter build apk --release --split-per-abi \
  --dart-define=API_URL=https://your-server.example.com:3000
```

This produces three smaller files:

| File | Target |
|---|---|
| `app-armeabi-v7a-release.apk` | Older 32-bit ARM devices |
| `app-arm64-v8a-release.apk` | Modern 64-bit ARM (most phones) |
| `app-x86_64-release.apk` | Emulators and x86 devices |

### Step 6 — Install the APK

```bash
# Via ADB (USB or ADB over WiFi)
adb install build/app/outputs/flutter-apk/app-release.apk

# Or: copy the .apk to the device and tap to install
#     (requires "Install unknown apps" permission enabled on the device)
```

---

## Environment Variables Reference

### Backend

| Variable | Default | Description |
|---|---|---|
| `PORT` | `3000` | TCP port the API server listens on |
| `CORS_ORIGIN` | `*` | `Access-Control-Allow-Origin` header value. Use your frontend URL for stricter security (e.g. `http://192.168.1.10:8080`) |
| `DB_PATH` | `tasks.db` | Path to the SQLite database file. In Docker this is set to `/data/tasks.db` (mounted volume) |

### docker-compose `.env` file

| Variable | Default | Description |
|---|---|---|
| `BACKEND_PORT` | `3000` | Host port mapped to the backend container |
| `FRONTEND_PORT` | `8080` | Host port mapped to the frontend Nginx container |
| `CORS_ORIGIN` | `*` | Forwarded to the backend container |
| `API_URL` | `http://localhost:3000` | Public URL of the backend, **baked into the Flutter web bundle at build time** |

### Flutter (compile-time constant)

| `--dart-define` key | Default | Description |
|---|---|---|
| `API_URL` | `http://localhost:3000` | Base URL of the backend API |

Pass at build/run time: `--dart-define=API_URL=https://your-server.com`

---

## API Reference

All endpoints are prefixed with `/api`. All responses are JSON.

### Lists

| Method | Path | Body | Description |
|---|---|---|---|
| `GET` | `/api/lists` | — | Get all lists ordered by position |
| `POST` | `/api/lists` | `{ "title": "string" }` | Create a new list |
| `PUT` | `/api/lists/:id` | `{ "title": "string" }` | Rename a list |
| `DELETE` | `/api/lists/:id` | — | Delete a list and all its tasks |
| `POST` | `/api/lists/reorder` | `{ "ids": ["id1", "id2", ...] }` | Reorder lists |

### Tasks

| Method | Path | Body | Description |
|---|---|---|---|
| `GET` | `/api/lists/:listId/tasks` | — | Get all tasks for a list |
| `POST` | `/api/lists/:listId/tasks` | `{ "title": "string" }` | Create a task |
| `PUT` | `/api/lists/:listId/tasks/:id` | `{ "title"?, "description"?, "completed"? }` | Update a task |
| `DELETE` | `/api/lists/:listId/tasks/:id` | — | Delete a task |
| `POST` | `/api/lists/:listId/tasks/reorder` | `{ "ids": ["id1", "id2", ...] }` | Reorder tasks |

### Sync (Android offline-first)

| Method | Path | Body | Description |
|---|---|---|---|
| `GET` | `/api/sync` | — | Get full snapshot: all lists and tasks |
| `POST` | `/api/sync` | `{ "lists": [...], "tasks": [...] }` | Bulk upsert from client; returns full server state |

---

## Features

- **Task Lists** — create, rename, delete, reorder via drag & drop
- **Tasks** — add to any list, check/uncheck, reorder via drag & drop
- **Descriptions** — tap any task to edit its title and write a longer description
- **Progress indicator** — per-list completion ring on the home screen
- **Web** — always live, changes persist to the server instantly
- **Android** — work offline, tap ↻ (Sync) to push all local changes to the server and pull the latest state

---

## Troubleshooting

### Web app still points to the old API URL after changing `API_URL`

`API_URL` is compiled into the Flutter bundle — it is not read at runtime. Rebuild the frontend:

```bash
# 1. Update API_URL in .env
# 2. Rebuild and restart the frontend container
docker compose build frontend
docker compose up -d frontend
```

### Android app cannot reach the backend

- Use your machine's LAN IP, not `localhost` (which refers to the phone on Android).
- Confirm the backend port (default `3000`) is not blocked by a firewall.
- Test from a browser or terminal: `curl http://<server-ip>:3000/api/lists`

### `flutter doctor` reports issues

Run `flutter doctor -v` for verbose output.

| Issue | Fix |
|---|---|
| Android toolchain missing | Install Android Studio, accept licences via `flutter doctor --android-licenses` |
| Xcode missing (macOS) | Install Xcode from the App Store |
| Chrome not found | Install Google Chrome |
| `cmdline-tools` missing | Android Studio → SDK Manager → SDK Tools → Android SDK Command-line Tools |

### SQLite database lost after restart

Data is lost only if you ran `docker compose down -v` (the `-v` flag deletes volumes).
Without `-v`, `docker compose down` and `docker compose restart` both preserve the `db_data` volume.

### Port already in use

Set a different port in `.env`:

```dotenv
BACKEND_PORT=3001
FRONTEND_PORT=8081
```

Then restart: `docker compose up -d`

### Docker build fails: `bun install --frozen-lockfile` error

Make sure the `backend/bun.lock` file is committed to the repository.
Generate it locally if missing: `cd backend && bun install`

### Docker build fails: Flutter `pub get` error

Make sure `frontend/pubspec.lock` is committed.
Generate it locally if missing: `cd frontend && flutter pub get`
