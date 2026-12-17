# Langusic

Learn a language from the songs you love. Pick any song on YouTube, follow its synced lyrics, and (in later sprints) get flashcards, quizzes and singing feedback in your native language.

Final Year Project. Jira board: LAN.

## Layout

| Folder | What it is |
|---|---|
| `app/` | Flutter app (Android, iOS, web) |
| `backend/` | FastAPI service: YouTube search and links, synced lyrics from LRCLIB. AI services join here in Sprint 2. |

## What works (Sprint 1)

- Sign up and log in with email and password, with the documented validation messages (AM-01, AM-03); password reset (AM-04, Firebase only)
- Choose native language, target language and level; change them later from the home screen (AM-05, AM-06)
- Search songs by text, or paste a YouTube link to open it directly (SP-01, SP-02, SP-03)
- Embedded YouTube player; audio and video are never downloaded (SP-04)
- Synced lyrics that highlight and scroll with the song; tap a line to jump to it (SP-05, LY-01)
- "Not supported yet" message when no synced lyrics exist (SP-06)
- Microphone explanation, permission handling, and recording a lyric line (SS-01; scoring comes in Sprint 3)

## Run the backend

```powershell
cd backend
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
copy .env.example .env   # then add YOUTUBE_API_KEY for text search
.venv\Scripts\python -m uvicorn app.main:app --reload --port 8080
```

Without `YOUTUBE_API_KEY`, pasted links and lyrics still work; text search explains that the key is missing.

Tests: `.venv\Scripts\python -m pytest`

## Run the app

```powershell
cd app
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
```

On an Android emulator use `--dart-define=API_BASE_URL=http://10.0.2.2:8080`.

Tests: `flutter test`

### Firebase

Without Firebase settings the app runs in **demo mode**: accounts are stored on the device only. To use Firebase Authentication and Firestore, create a Firebase project, enable Email/Password sign-in and Firestore, and pass its web app settings:

```powershell
flutter run -d chrome `
  --dart-define=API_BASE_URL=http://localhost:8080 `
  --dart-define=FIREBASE_API_KEY=... `
  --dart-define=FIREBASE_APP_ID=... `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... `
  --dart-define=FIREBASE_PROJECT_ID=... `
  --dart-define=FIREBASE_AUTH_DOMAIN=....firebaseapp.com
```

## Deploy

- Backend: `backend/Dockerfile` runs on Google Cloud Run (`gcloud run deploy langusic-api --source backend --set-env-vars YOUTUBE_API_KEY=...`).
- App: `flutter build web --dart-define=API_BASE_URL=<Cloud Run URL>` and host `app/build/web` on Firebase Hosting.

## Content rules

Lyrics are fetched when a song is opened and are never stored on our server. Videos play only through YouTube's official embedded player.
