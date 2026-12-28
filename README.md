# MindCare — AI-Powered Mental Health Companion

MindCare is a full-stack mental health companion application built with **Flutter** (frontend) and **FastAPI** (backend). It combines daily mood journaling with local NLP emotion analysis, a RAG-enhanced **Google Gemini** counseling chatbot, **WHO-5** well-being assessments, and interactive emotional analytics.

---

## Features

- **AI-Enhanced Journaling (Diary)**
  - Create, edit, view, and delete personal diary entries with calendar-based browsing.
  - Automatic emotion classification and emoji mapping using a hybrid local NLP pipeline.
  - Standalone sentiment analysis endpoint (`/analyze-sentiment`).
- **Context-Aware AI Companion (Chat)**
  - Real-time streaming conversations powered by **Google Gemini (`gemini-2.5-flash`)**.
  - Retrieval-Augmented Generation (RAG) backed by **PostgreSQL + pgvector** and **`models/gemini-embedding-001`** (3072-dim embeddings) over curated psychological support knowledge cards (`backend/init_knowledge.py`).
  - Session management with history, previews, and per-session emotion tracking.
- **Mood Tracker & Analytics**
  - Daily mood summaries, journaling streaks, trend charts (`fl_chart`), and AI-generated insights.
- **WHO-5 Well-Being Assessment**
  - Standardized WHO-5 screening flow with persistent history and latest-result tracking.
- **User Account & Profile**
  - Firebase Authentication on the client and Firebase Admin verification on the backend.
  - Profile management, avatar upload (served from `/uploads`), theme toggling (glassmorphism UI with dark/light support), privacy, notification, and help screens.

---

## Architecture & Tech Stack

| Layer | Technology |
| --- | --- |
| **Frontend** (`frondend/`) | Flutter (Dart SDK `^3.8.1`), Provider, Firebase Core / Auth / Cloud Firestore, `fl_chart`, `table_calendar`, `flutter_markdown`, `image_picker` |
| **Backend** (`backend/`) | Python 3.10, FastAPI, Uvicorn, SQLAlchemy, Pydantic, `python-dotenv`, `firebase-admin`, `google-generativeai` |
| **NLP / Emotion Pipeline** | `mehmet0sahinn/distilbert-emotion` (6-class emotion: sadness, joy, love, anger, fear, surprise), `cardiffnlp/twitter-roberta-base-sentiment-latest` + NLTK VADER (polarity scoring) |
| **Database** | PostgreSQL 15 with `pgvector` (`pgvector/pgvector:pg15`) |
| **Infrastructure** | Docker & Docker Compose |

---

## Project Structure

```text
mentalhealth_app/
├── backend/
│   ├── main.py                    # FastAPI entrypoint, CORS, DB & router setup
│   ├── models.py                  # SQLAlchemy ORM models (including pgvector embeddings)
│   ├── schemas.py                 # Pydantic request/response schemas
│   ├── crud.py                    # Database access helpers
│   ├── dependencies.py            # DB session & Firebase Auth dependencies
│   ├── database.py                # Engine & SessionLocal setup
│   ├── init_db.py                 # Database initialization script
│   ├── init_knowledge.py          # Seeds psychological knowledge cards + embeddings
│   ├── migrate_db.py              # Adds chat_sessions emotion/preview columns
│   ├── routers/
│   │   ├── users.py               # User creation, deletion, avatar upload
│   │   ├── diary.py               # Diary CRUD & sentiment analysis
│   │   ├── chat.py                # Streaming AI chat (RAG + Gemini) & sessions
│   │   ├── mood.py                # Daily mood summaries & streaks
│   │   └── assessments.py         # WHO-5 well-being assessments
│   ├── src/
│   │   └── emotion_classifier.py  # Hybrid DistilBERT + RoBERTa + VADER classifier
│   ├── Dockerfile
│   ├── .dockerignore
│   └── requirements.txt
├── frondend/                      # Flutter application
│   ├── assets/                    # Images & icons
│   ├── lib/
│   │   ├── config.dart            # API base URL configuration (web/emulator/device)
│   │   ├── main.dart              # App bootstrap & providers
│   │   ├── components/            # Shared UI components (incl. glassmorphism)
│   │   ├── providers/             # ChatProvider, ThemeProvider
│   │   ├── services/              # ApiService, AuthService
│   │   └── screens/               # Welcome, Login, Signup, Home, Chat, Diary,
│   │                              # Emotions, WHO-5 Assessment, Settings
│   └── pubspec.yaml
├── docs/                          # System design, diagrams & evaluation docs
└── docker-compose.yml             # PostgreSQL (pgvector) + FastAPI services
```

> Note: The frontend directory is intentionally named `frondend/` in this repository.

---

## Prerequisites

- **Flutter SDK** (Dart `^3.8.1`)
- **Python 3.10+** (if running the backend outside Docker)
- **Docker & Docker Compose**
- **Firebase project** (Authentication enabled + service account credentials)
- **Google Gemini API Key**

---

## Setup Guide

### 1. Backend (Docker Compose)

1. Create `backend/.env` with your environment variables:

   ```env
   GEMINI_API_KEY=your_gemini_api_key
   DATABASE_URL=postgresql://mental_health_user:postgres123@db:5432/mental_health_db
   # Optional: override PostgreSQL defaults used by docker-compose.yml
   # POSTGRES_USER=mental_health_user
   # POSTGRES_PASSWORD=postgres123
   # POSTGRES_DB=mental_health_db
   ```

2. Place your Firebase Admin credentials file at `backend/serviceAccountKey.json` (gitignored — never commit this file).

3. Build and start PostgreSQL (`pgvector`) and the FastAPI server:

   ```bash
   docker compose up --build -d
   ```

   - API URL: `http://localhost:8000`
   - Interactive Swagger docs: `http://localhost:8000/docs`
   - Health check: `http://localhost:8000/health`
   - PostgreSQL host port: `5433` (mapped to container port `5432`)

4. *(Optional)* Seed the RAG psychological knowledge base with Gemini embeddings:

   ```bash
   docker compose exec api python init_knowledge.py
   ```

5. *(Optional)* If upgrading an existing database missing `chat_sessions` columns, run:

   ```bash
   docker compose exec api python migrate_db.py
   ```

> On first startup, the backend downloads Hugging Face models (`mehmet0sahinn/distilbert-emotion` and `cardiffnlp/twitter-roberta-base-sentiment-latest`) and NLTK corpora into its cache (excluded from Git via `.gitignore`).

### 2. Frontend (Flutter)

1. Install dependencies:

   ```bash
   cd frondend
   flutter pub get
   ```

2. Configure Firebase:
   - Ensure `lib/firebase_options.dart` and platform configs (e.g. `android/app/google-services.json`) match your Firebase project.

3. Configure the backend URL in `frondend/lib/config.dart`:
   - Web / iOS simulator: `http://127.0.0.1:8000`
   - Android emulator: set `useRealDevice = false` (`http://10.0.2.2:8000`)
   - Physical Android device: set `useRealDevice = true` and update `deviceBaseUrl` to your machine's LAN IP

4. Run the app:

   ```bash
   flutter run
   ```

---

## API Endpoints Overview

| Group | Method | Path | Description |
| --- | --- | --- | --- |
| System | `GET` | `/` | Root status response |
| System | `GET` | `/health` | Health check |
| Users | `POST` | `/users` | Register / sync user profile |
| Users | `DELETE` | `/users/me` | Delete current user account |
| Users | `POST` | `/users/me/avatar` | Upload user avatar |
| Diary | `GET` | `/diaries` | List diary entries |
| Diary | `POST` | `/diaries` | Create diary entry with emotion analysis |
| Diary | `PUT` | `/diaries/{diary_id}` | Update diary entry |
| Diary | `DELETE` | `/diaries/{diary_id}` | Delete diary entry |
| Diary | `POST` | `/analyze-sentiment` | Analyze text sentiment & emotion |
| Chat | `POST` | `/chat/stream` | Streaming AI counseling chat (RAG + Gemini) |
| Chat | `POST` | `/chat/sessions` | Create chat session |
| Chat | `GET` | `/chat/sessions` | List chat sessions |
| Chat | `DELETE` | `/chat/sessions/{session_id}` | Delete chat session |
| Chat | `POST` | `/chat/save` | Save chat message |
| Chat | `GET` | `/chat/messages/{session_id}` | Get messages for a session |
| Chat | `GET` | `/chat/history` | Get user chat history |
| Mood | `GET` | `/mood/daily-summary` | Daily mood summary & insights |
| Mood | `GET` | `/mood/streak` | Current journaling/mood streak |
| Assessments | `POST` | `/assessments/who5` | Submit WHO-5 assessment |
| Assessments | `GET` | `/assessments/who5/latest` | Get latest WHO-5 result |
| Assessments | `GET` | `/assessments/who5/history` | Get WHO-5 history |

---

## Security Notes

- Never commit `backend/.env`, `backend/serviceAccountKey.json`, model caches (`backend/src/hf_cache/`), or user-uploaded media (`backend/uploads/`). All of these are listed in `.gitignore`.
- Before publishing publicly, review Firebase client configuration files (`google-services.json`, `firebase_options.dart`) and configure appropriate API key restrictions in Google Cloud / Firebase Console.
