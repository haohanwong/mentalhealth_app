# Chapter 4: System Design

This chapter presents a comprehensive and detailed description of the system design for MindCare, an AI-powered mental health companion application. The chapter covers the overall system architecture, the specifications of each component, the detailed software and database design, and the interaction workflows between all system components. The information provided in this chapter is intended to be sufficient for another developer to fully reconstruct the MindCare system from scratch.

---

## 4.1 System Block Diagram

### 4.1.1 High-Level System Architecture

MindCare adopts a modern **three-tier client-server architecture** consisting of a Presentation Tier (Flutter mobile application), a Logic Tier (FastAPI backend server), and a Data Tier (PostgreSQL database with AI extensions). In addition, two external cloud services are integrated: **Firebase Authentication** for identity management and **Google Gemini API** for generative AI capabilities.

The following block diagram illustrates the top-down view of the entire system, showing how data flows between each major component:

```mermaid
graph TD
    subgraph "Presentation Tier – Flutter Mobile App"
        A[UI Screens<br/>Welcome / Home / Chat / Diary / Assessment] --> B[Provider State Management<br/>ChatProvider / DiaryProvider / ThemeProvider]
        B --> C[ApiService<br/>HTTP REST Client]
        B --> D[AuthService<br/>Firebase Auth SDK]
    end

    subgraph "Identity & Security Layer"
        D -- "Email & Password" --> E[Firebase Authentication<br/>Google Cloud]
        E -- "JWT ID Token" --> D
    end

    subgraph "Logic Tier – FastAPI Backend Server"
        C -- "HTTPS + Bearer Token" --> F[FastAPI Application<br/>main.py + Uvicorn ASGI]
        F --> G[Security Middleware<br/>dependencies.py – Token Verification]
        G --> H[API Routers<br/>users / diary / chat / mood / assessments]
        H --> I[CRUD Operations Layer<br/>crud.py]
        H --> J[Emotion Analysis Service<br/>EmotionAnalyzer – BERT Model]
        H --> K[RAG Engine<br/>Embedding + Vector Search + Prompt Construction]
    end

    subgraph "Data Tier – Persistence & AI"
        I --> L[(PostgreSQL 15<br/>Relational Tables)]
        K -- "Text → Vector" --> M[Google Gemini Embedding API<br/>gemini-embedding-001]
        M -- "768-dim Vector" --> K
        K -- "Cosine Similarity" --> N[(pgvector Extension<br/>knowledge_cards table)]
        K -- "System Prompt + Context" --> O[Google Gemini LLM<br/>gemini-2.5-flash]
        O -- "Streamed Response" --> H
    end

    E -- "UID Verification" --> G
```

**Figure 4.1: MindCare System Architecture Block Diagram**

### 4.1.2 Block Functionality Description

Each block in Figure 4.1 serves a specific purpose in the system. The following table provides a detailed description of every component:

| Block | Layer | Functionality |
|:------|:------|:-------------|
| **UI Screens** | Presentation | Renders the user interface including Welcome, Home Dashboard, AI Chat, Mood Diary, and WHO-5 Assessment screens. Built with Flutter's Material 3 widget system and a custom Glassmorphism design system using `BackdropFilter`. |
| **Provider State Management** | Presentation | Implements the reactive state management pattern using `ChangeNotifier`. Three providers (`ChatProvider`, `DiaryProvider`, `ThemeProvider`) hold application state and notify the UI of changes, decoupling business logic from widgets. |
| **ApiService** | Presentation | A static Dart class that encapsulates all HTTP communication with the FastAPI backend. Handles JSON serialization/deserialization, attaches Firebase JWT tokens to request headers, and manages timeouts (15-second default). |
| **AuthService** | Presentation | Wraps the `firebase_auth` package to provide `signIn()`, `signUp()`, `signOut()`, and `getIdToken()` methods. Manages the user authentication lifecycle on the client side. |
| **Firebase Authentication** | Identity | A Google Cloud service that manages user registration, login, and session tokens. Supports Email/Password authentication. Issues RS256-signed JWT ID Tokens that are verified server-side. |
| **FastAPI Application** | Logic | The central application server running on Uvicorn (ASGI). Initializes the database connection, registers all API routers, configures CORS middleware, and provides health-check endpoints. Entry point is `main.py`. |
| **Security Middleware** | Logic | Implemented in `dependencies.py`. Extracts the `Authorization: Bearer <token>` header from each request, verifies the JWT using the Firebase Admin SDK with `auth.verify_id_token()`, and returns the authenticated `firebase_uid`. Rejects unauthorized requests with HTTP 401. |
| **API Routers** | Logic | Five modular router files (`users.py`, `diary.py`, `chat.py`, `mood.py`, `assessments.py`) that define all REST API endpoints. Each router handles request validation, calls CRUD functions, and returns structured JSON responses. |
| **CRUD Operations** | Logic | Centralized database access layer in `crud.py`. Provides functions for creating, reading, updating, and deleting Users, Diaries, ChatSessions, ChatMessages, and WHO5Assessments using SQLAlchemy ORM queries. |
| **Emotion Analysis Service** | Logic | A BERT-based transformer model (`EmotionAnalyzer`) loaded as a singleton at server startup. Classifies text into emotional categories (joy, sadness, anger, fear, surprise, love, etc.) and maps results to emoji representations. Used for both diary entries and chat session emotion tracking. |
| **RAG Engine** | Logic | Implements Retrieval-Augmented Generation. Converts user messages to vector embeddings via Google's embedding API, performs cosine similarity search on the `knowledge_cards` table to retrieve the top 3 relevant psychological strategies, then constructs an augmented system prompt for Gemini. |
| **PostgreSQL 15** | Data | The primary relational database storing all user data, diary entries, chat sessions, chat messages, and WHO-5 assessment records. Managed via SQLAlchemy ORM with automatic schema creation on server startup. |
| **pgvector Extension** | Data | A PostgreSQL extension that enables storing and querying high-dimensional vector embeddings. The `knowledge_cards` table stores 768-dimensional vectors alongside professional psychological strategies, enabling semantic similarity search using the `<=>` (cosine distance) operator. |
| **Gemini Embedding API** | Data/AI | Google's `gemini-embedding-001` model that converts text into 768-dimensional dense vector representations. Used in the RAG pipeline to vectorize user queries for similarity matching. |
| **Gemini LLM** | Data/AI | Google's `gemini-2.5-flash` large language model used for generating empathetic, contextually-aware chat responses. Receives a system prompt containing the user's conversation history, retrieved psychological strategies, and behavioral guidelines. Outputs are streamed via Server-Sent Events (SSE). |

### 4.1.3 System Data Flow Summary

The overall data flow through the system can be summarized as follows:

1. The user interacts with the **Flutter UI**, which triggers state changes in the **Provider** layer.
2. The Provider calls methods on **ApiService**, which sends authenticated HTTP requests to the **FastAPI backend**.
3. The backend **Security Middleware** verifies the Firebase JWT token and extracts the user identity.
4. The appropriate **API Router** processes the request, invoking **CRUD operations** for database access and/or **AI services** (Emotion Analysis, RAG Engine) for intelligent processing.
5. Results are returned as JSON (or SSE stream for chat) back through the chain to the Flutter UI, which re-renders reactively.

---

## 4.2 System Components Specifications

This section provides the detailed technical specifications for each major component of the MindCare system, including the exact versions, libraries, and configurations required to rebuild the system.

### 4.2.1 Frontend Component Specifications

The mobile application is developed using the Flutter framework, enabling cross-platform deployment to both Android and iOS from a single codebase.

| Specification | Detail |
|:-------------|:-------|
| **Framework** | Flutter SDK (Dart SDK ≥ 3.8.1) |
| **Programming Language** | Dart |
| **State Management** | Provider pattern with `ChangeNotifier` |
| **UI Design System** | Material 3 with custom Glassmorphism effects |
| **Target Platforms** | Android (API 21+), iOS (12.0+) |
| **Minimum Build Tools** | Android Studio / Xcode |

**Key Dependencies (from `pubspec.yaml`):**

| Package | Version | Purpose |
|:--------|:--------|:--------|
| `firebase_core` | ^4.0.0 | Firebase platform initialization |
| `firebase_auth` | ^6.0.0 | User authentication (Email/Password) |
| `provider` | ^6.1.2 | Reactive state management |
| `http` | ^1.4.0 | HTTP client for REST API calls |
| `fl_chart` | ^0.68.0 | Mood trend visualization (line/bar charts) |
| `table_calendar` | ^3.0.9 | Calendar widget for diary organization |
| `flutter_markdown` | ^0.7.7+1 | Rendering AI chat responses with markdown formatting |
| `intl` | ^0.18.0 | Date formatting and localization |
| `flutter_svg` | ^2.0.09 | SVG asset rendering |
| `fluttertoast` | ^8.2.4 | Toast notification messages |
| `image_picker` | 1.0.8 | Camera/gallery image selection |

**Frontend Application Structure:**

The Flutter application is organized into four main directories under `lib/`:

```
lib/
├── main.dart              # App entry point, Firebase init, Provider setup
├── config.dart            # Backend URL configuration
├── constants.dart         # Theme colors and constants
├── firebase_options.dart  # Auto-generated Firebase config
├── providers/             # State management classes
│   ├── chat_provider.dart     # Chat session and message state
│   ├── diary_provider.dart    # Diary entries state
│   └── theme_provider.dart    # Dark/light mode toggle
├── services/              # External communication
│   ├── api_service.dart       # All HTTP calls to FastAPI backend
│   └── auth_service.dart      # Firebase authentication wrapper
├── screens/               # UI pages
│   ├── welcome/               # Splash and welcome screen
│   ├── auth/                  # Authentication flow
│   ├── login/                 # Login page
│   ├── signup/                # Registration page
│   ├── home/                  # Main dashboard
│   ├── chat/                  # AI counseling chatbot
│   ├── diary/                 # Mood diary with calendar
│   ├── emotions/              # Emotion analytics
│   ├── assessment/            # WHO-5 well-being test
│   └── setting/               # User preferences
└── components/            # Reusable UI widgets
```

### 4.2.2 Backend Component Specifications

The backend is a Python-based REST API server that handles all business logic, data persistence, and AI integration.

| Specification | Detail |
|:-------------|:-------|
| **Language** | Python 3.10+ |
| **Web Framework** | FastAPI 0.109+ |
| **ASGI Server** | Uvicorn |
| **ORM** | SQLAlchemy 2.0 (Synchronous mode) |
| **Data Validation** | Pydantic v2 (via FastAPI) |
| **Containerization** | Docker + Docker Compose |

**Key Dependencies (from `requirements.txt`):**

| Package | Purpose |
|:--------|:--------|
| `fastapi` | Asynchronous web framework with auto-generated OpenAPI docs |
| `uvicorn` | ASGI server for running FastAPI |
| `sqlalchemy` | Database ORM for PostgreSQL |
| `psycopg2-binary` | PostgreSQL database adapter |
| `pgvector` | SQLAlchemy integration for pgvector extension |
| `google-generativeai` | Google Gemini API SDK for LLM and embeddings |
| `firebase-admin` | Server-side Firebase token verification |
| `langdetect` | Automatic language detection for multilingual support |
| `python-dotenv` | Environment variable management |
| `transformers` / `torch` | BERT-based emotion analysis model |

**Backend Application Structure:**

```
backend/
├── main.py                # FastAPI app creation, middleware, router registration
├── database.py            # SQLAlchemy engine and session factory
├── models.py              # ORM model definitions (6 tables)
├── schemas.py             # Pydantic request/response schemas
├── crud.py                # Database CRUD operations
├── dependencies.py        # Firebase JWT verification middleware
├── utils.py               # Utility functions (sensitive content detection)
├── init_knowledge.py      # Script to populate knowledge_cards with embeddings
├── routers/               # API endpoint modules
│   ├── users.py               # User registration and sync
│   ├── diary.py               # Diary CRUD + emotion analysis
│   ├── chat.py                # AI chat with RAG + streaming
│   ├── mood.py                # Mood analytics + AI trend analysis
│   └── assessments.py         # WHO-5 well-being assessments
├── src/
│   └── emotion_analyzer.py    # BERT-based emotion classification
├── Dockerfile             # Container image definition
├── requirements.txt       # Python dependencies
├── serviceAccountKey.json # Firebase admin credentials
└── .env                   # Environment variables (API keys, DB URL)
```

### 4.2.3 Database Specifications

| Specification | Detail |
|:-------------|:-------|
| **Database Engine** | PostgreSQL 15 |
| **Docker Image** | `pgvector/pgvector:pg15` (includes pgvector pre-installed) |
| **Vector Extension** | pgvector (for 768-dimensional embeddings) |
| **Connection** | `postgresql://mental_health_user:postgres123@db:5432/mental_health_db` |
| **Host Port Mapping** | Container port 5432 → Host port 5433 |
| **Data Persistence** | Docker named volume `postgres_data` |

### 4.2.4 AI and Machine Learning Specifications

| Component | Model | Purpose |
|:----------|:------|:--------|
| **Chat Generation** | Gemini 2.5 Flash | Empathetic conversation generation with streaming output |
| **Text Embedding** | gemini-embedding-001 | Convert text to 768-dim vectors for RAG similarity search |
| **Mood Trend Analysis** | Gemini 1.5 Flash | Analyze diary corpus to extract triggers and recommendations |
| **Emotion Classification** | BERT-based transformer | Classify text into 8+ emotion categories (joy, sadness, anger, fear, surprise, love, etc.) |

### 4.2.5 Infrastructure and Deployment Specifications

The entire backend infrastructure is containerized using Docker Compose. The `docker-compose.yml` defines two services:

```yaml
version: '3.8'
services:
  db:
    image: pgvector/pgvector:pg15
    environment:
      POSTGRES_USER: mental_health_user
      POSTGRES_PASSWORD: postgres123
      POSTGRES_DB: mental_health_db
    ports:
      - "5433:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U mental_health_user -d mental_health_db"]
      interval: 5s
      timeout: 5s
      retries: 5

  api:
    build:
      context: ./backend
    ports:
      - "8000:8000"
    volumes:
      - ./backend:/app
    environment:
      - DATABASE_URL=postgresql://mental_health_user:postgres123@db:5432/mental_health_db
    env_file:
      - ./backend/.env
    depends_on:
      db:
        condition: service_healthy

volumes:
  postgres_data:
```

**Key Design Decisions in Docker Compose:**
- The `db` service uses a health check (`pg_isready`) to ensure PostgreSQL is fully initialized before the API service starts, preventing connection errors on startup.
- The `api` service mounts the `./backend` directory as a volume, enabling hot-reload during development.
- The database data is persisted in a named Docker volume (`postgres_data`), ensuring data survives container restarts.

---

## 4.3 Software and Database Design

This section details the internal software design of MindCare, including the database schema, the class design for both frontend and backend, and the AI pipeline design.

### 4.3.1 Database Schema Design

The PostgreSQL database contains six tables. The schema is automatically created by SQLAlchemy ORM on server startup via `models.Base.metadata.create_all()`. The following Entity-Relationship diagram shows the relationships between all tables:

```mermaid
erDiagram
    USERS ||--o{ DIARIES : "has many"
    USERS ||--o{ CHAT_SESSIONS : "has many"
    USERS ||--o{ WHO5_ASSESSMENTS : "has many"
    CHAT_SESSIONS ||--o{ CHAT_MESSAGES : "contains"
    KNOWLEDGE_CARDS }o--o| CHAT_SESSIONS : "provides context"

    USERS {
        int id PK
        string firebase_uid UK
        string email UK
        string name
        datetime created_at
    }
    DIARIES {
        int id PK
        int user_id FK
        string title
        text content
        string mood
        string weather
        datetime date
        datetime created_at
        datetime updated_at
    }
    CHAT_SESSIONS {
        int id PK
        int user_id FK
        datetime created_at
        datetime last_message_at
        int message_count
        boolean is_active
        datetime session_date
        string session_emotion
        string session_emoji
        string last_message_preview
    }
    CHAT_MESSAGES {
        int id PK
        int session_id FK
        string sender
        text text_content
        datetime timestamp
        boolean is_welcome
        boolean is_error
    }
    KNOWLEDGE_CARDS {
        int id PK
        string category
        text scenario
        text strategy
        vector embedding
    }
    WHO5_ASSESSMENTS {
        int id PK
        int user_id FK
        int score
        json answers
        datetime created_at
    }
```

**Figure 4.2: Entity-Relationship Diagram**

#### SQL DDL for Database Reconstruction

The following SQL statements represent the database schema. These are equivalent to the SQLAlchemy models defined in `models.py` and can be used to manually recreate the database:

```sql
-- Enable the pgvector extension for AI vector search
CREATE EXTENSION IF NOT EXISTS vector;

-- Table: users
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    firebase_uid VARCHAR UNIQUE NOT NULL,
    email VARCHAR UNIQUE NOT NULL,
    name VARCHAR,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Table: diaries
CREATE TABLE diaries (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR,
    content TEXT,
    mood VARCHAR,
    weather VARCHAR,
    date TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Table: chat_sessions
CREATE TABLE chat_sessions (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_message_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    message_count INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    session_date TIMESTAMP,
    session_emotion VARCHAR,
    session_emoji VARCHAR,
    last_message_preview VARCHAR
);

-- Table: chat_messages
CREATE TABLE chat_messages (
    id SERIAL PRIMARY KEY,
    session_id INTEGER REFERENCES chat_sessions(id),
    sender VARCHAR,
    text TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_welcome BOOLEAN DEFAULT FALSE,
    is_error BOOLEAN DEFAULT FALSE
);

-- Table: knowledge_cards (RAG knowledge base with vector embeddings)
CREATE TABLE knowledge_cards (
    id SERIAL PRIMARY KEY,
    category VARCHAR,
    scenario TEXT,
    strategy TEXT,
    embedding VECTOR(768)
);

-- Table: who5_assessments
CREATE TABLE who5_assessments (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
    score INTEGER,
    answers JSON,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### Table Design Rationale

| Table | Purpose | Key Design Decision |
|:------|:--------|:-------------------|
| **users** | Stores user profiles linked to Firebase UIDs | Only `firebase_uid` is stored (not passwords), delegating security to Firebase. The `firebase_uid` column has a unique index for fast lookup. |
| **diaries** | Stores personal journal entries with AI-detected emotions | The `mood` field stores an emoji string auto-assigned by the backend's emotion analysis model. The `weather` field stores the user's manual weather selection (e.g., "Sunny"). |
| **chat_sessions** | Groups chat messages into logical conversations | Includes `session_emotion` and `session_emoji` fields that are updated after each user message using aggregated emotion analysis of all messages in the session. |
| **chat_messages** | Individual messages between user and AI bot | The `sender` field is either `"user"` or `"bot"`. Special flags `is_welcome` and `is_error` mark system-generated messages that should be excluded from emotion analysis. |
| **knowledge_cards** | Professional psychological strategies with vector embeddings | The `embedding` column (768-dim vector) enables cosine similarity search via pgvector. Each card contains a `scenario` (when to apply) and a `strategy` (what advice to give). |
| **who5_assessments** | WHO-5 Well-Being Index test results | The `answers` field uses PostgreSQL's native JSON type to store the array of 5 individual question scores, while `score` stores the computed total (0–25). |

### 4.3.2 Backend Class and Module Design

The backend follows a layered architecture pattern: **Router → CRUD → Model**, with cross-cutting concerns handled by middleware and utility modules.

**Pydantic Schema Design (schemas.py):**

The backend uses Pydantic v2 models to validate all incoming requests and structure all outgoing responses. The key schema classes are:

| Schema Class | Type | Fields | Purpose |
|:------------|:-----|:-------|:--------|
| `UserCreate` | Request | `firebase_uid`, `email`, `name` | User registration/sync |
| `DiaryCreate` | Request | `title`, `content`, `weather`, `date` | Create/update diary entry |
| `ChatRequest` | Request | `user_message`, `session_id` | Send chat message |
| `WHO5AssessmentCreate` | Request | `score`, `answers` | Submit assessment |
| `ChatMessage` | Response | `id`, `session_id`, `sender`, `text`, `timestamp` | Chat message record |
| `SentimentResult` | Response | `date`, `primary_emotion`, `emotion_scores`, `summary` | Sentiment analysis result |
| `MoodSummaryResponse` | Response | `entries`, `overall_trend`, `recommendations`, `triggers`, `current_streak` | Mood analytics dashboard data |

**API Router Design:**

Each router module handles a specific domain of the application:

| Router File | Prefix | Endpoints | Description |
|:-----------|:-------|:----------|:-----------|
| `users.py` | `/users` | `POST /users` | Syncs Firebase user with local database. Creates a new user record if the `firebase_uid` doesn't exist. |
| `diary.py` | `/diaries` | `GET`, `POST`, `PUT`, `DELETE /diaries` + `POST /analyze-sentiment` | Full CRUD for diary entries. Each create/update triggers automatic emotion analysis via the BERT model. The sentiment endpoint returns cached emotion data for chart visualization. |
| `chat.py` | `/chat` | `POST /chat/stream`, `POST /chat/sessions`, `GET /chat/sessions`, `GET /chat/messages/{id}`, `DELETE /chat/sessions/{id}` | AI chat with RAG-enhanced streaming responses. Manages chat sessions and message persistence. |
| `mood.py` | `/mood` | `GET /mood/daily-summary`, `GET /mood/streak` | Aggregates diary and chat emotion data into daily mood summaries. Uses Gemini to analyze diary text for triggers and recommendations. Calculates user activity streaks for gamification. |
| `assessments.py` | `/assessments` | `POST /assessments/who5`, `GET /assessments/who5/latest`, `GET /assessments/who5/history` | WHO-5 Well-Being Index assessment submission and history retrieval. |

### 4.3.3 Frontend Class Design

The Flutter frontend follows a **Service-Provider-Screen** architecture pattern:

**Services Layer** — handles external communication:

| Class | File | Key Methods | Description |
|:------|:-----|:-----------|:-----------|
| `ApiService` | `api_service.dart` | `syncUser()`, `getDiaries()`, `createDiary()`, `updateDiary()`, `deleteDiary()`, `createChatSession()`, `saveChatMessage()`, `getChatHistory()`, `getChatSessions()`, `submitWHO5()`, `getLatestWHO5()`, `getWHO5History()` | Static class containing all HTTP methods. Automatically attaches Firebase JWT tokens via `_getHeaders()`. Uses 15-second timeout for all requests. |
| `AuthService` | `auth_service.dart` | `signIn()`, `signUp()`, `signOut()`, `getToken()` | Wraps Firebase Auth SDK operations. Provides token refresh capability with `forceRefresh` parameter. |

**Providers Layer** — manages reactive application state:

| Class | File | Extends | State Variables | Description |
|:------|:-----|:--------|:---------------|:-----------|
| `ChatProvider` | `chat_provider.dart` | `ChangeNotifier` | `messages`, `sessions`, `currentSessionId`, `isLoading` | Manages chat message lists, session switching, and loading states. Calls `notifyListeners()` to trigger UI rebuilds. |
| `DiaryProvider` | `diary_provider.dart` | `ChangeNotifier` | `diaries`, `selectedDate`, `isLoading` | Manages diary entry lists, calendar date selection, and CRUD operation states. |
| `ThemeProvider` | `theme_provider.dart` | `ChangeNotifier` | `themeMode` | Toggles between `ThemeMode.light` and `ThemeMode.dark`. |

**Screen Modules:**

| Screen Directory | Purpose | Key UI Elements |
|:----------------|:--------|:---------------|
| `welcome/` | App splash and introduction | Animated welcome screen with app branding |
| `login/` + `signup/` | User authentication | Email/password form fields with validation |
| `home/` | Main dashboard | Mood sparkline, wellness score, quick-action cards, streak counter |
| `chat/` | AI counseling chatbot | Message bubbles, session list, streaming text display, emotion indicators |
| `diary/` | Mood diary with calendar | `TableCalendar` widget, diary entry cards with emotion emojis, CRUD dialogs |
| `emotions/` | Emotion analytics | `fl_chart` bar/line charts showing emotion distribution and trends |
| `assessment/` | WHO-5 well-being test | 5-question survey form, score visualization, history tracking |
| `setting/` | User preferences | Theme toggle, account management, logout |

### 4.3.4 RAG (Retrieval-Augmented Generation) Pipeline Design

The RAG system is the core intelligence mechanism that ensures the AI chatbot provides professionally grounded responses rather than generic LLM output. The pipeline operates in four stages:

**Stage 1: Context-Aware Query Construction**
Rather than using only the current user message, the system constructs a richer query by concatenating the last 2 historical user messages with the current message:
```python
context_msgs = user_recent_msgs[-2:] + [user_message]
rag_query_context = "\n".join(context_msgs)
```

**Stage 2: Vector Embedding**
The concatenated query is sent to Google's embedding API to produce a 768-dimensional vector:
```python
emb_result = genai.embed_content(
    model="models/gemini-embedding-001",
    content=rag_query_context,
    task_type="semantic_similarity"
)
user_vector = emb_result['embedding']
```

**Stage 3: Similarity Search with Soft-Bound Thresholds**
The system queries the `knowledge_cards` table using pgvector's cosine distance operator, then applies two confidence thresholds:
```python
cards_with_dist = db.query(
    models.KnowledgeCard,
    models.KnowledgeCard.embedding.cosine_distance(user_vector).label("distance")
).order_by("distance").limit(3).all()

HIGH_CONFIDENCE = 0.25   # Strong match → must use
MEDIUM_CONFIDENCE = 0.40  # Soft match → use if relevant
```
- **High Confidence (distance ≤ 0.25):** Strategy is marked as "Core Strategy" and the AI is instructed to prioritize it.
- **Medium Confidence (0.25 < distance ≤ 0.40):** Strategy is marked as "Related Reference" and the AI decides if it's applicable.
- **No Match (distance > 0.40):** The AI falls back to active listening and empathetic validation.

**Stage 4: Prompt Augmentation and Generation**
The retrieved strategies are injected into the system prompt alongside behavioral guidelines:
```python
sys_instr = (
    "You are a warm, empathetic peer supporter. "
    "Give brief, compassionate responses—no more than 2-3 short sentences. "
    f"{retrieved_strategies}"  # Injected RAG context
)
model = genai.GenerativeModel('gemini-2.5-flash', system_instruction=sys_instr)
```

The following flowchart illustrates the complete RAG pipeline:

```mermaid
flowchart TD
    A[User sends message] --> B[Concatenate with last 2 messages]
    B --> C[Generate 768-dim embedding via Gemini API]
    C --> D[Cosine similarity search on knowledge_cards]
    D --> E{Distance threshold check}
    E -->|≤ 0.25| F[Core Strategy - Must prioritize]
    E -->|0.25-0.40| G[Related Reference - Use if relevant]
    E -->|> 0.40| H[No match - Active listening mode]
    F --> I[Construct augmented system prompt]
    G --> I
    H --> I
    I --> J[Send to Gemini LLM with chat history]
    J --> K[Stream response via SSE to Flutter]
    K --> L[Save user + bot messages to DB]
    L --> M[Update session emotion via BERT analysis]
```

**Figure 4.3: RAG Pipeline Flowchart**

### 4.3.5 Emotion Analysis Design

The system employs a dual-model emotion analysis approach:

1. **BERT-based Local Model (`EmotionAnalyzer`):** Loaded once at server startup as a singleton. Used for real-time emotion classification of diary entries (at write-time) and chat sessions (after each user message). Classifies text into categories: joy, sadness, anger, fear, surprise, love, and additional nuanced emotions (peace, melancholy, bittersweet, nostalgia, relief, uncertainty).

2. **Emoji Mapping:** Each detected emotion is mapped to a corresponding emoji for visual display:

| Emotion | Emoji | Emotion | Emoji |
|:--------|:------|:--------|:------|
| joy | 😊 | fear | 😨 |
| sadness | 😢 | surprise | 😲 |
| anger | 😠 | love | ❤️ |
| PEACE | 😌 | MELANCHOLY | 🌧️ |
| BITTERSWEET | 🥲 | NOSTALGIA | 🕰️ |
| RELIEF | 😮‍💨 | UNCERTAINTY | 🤔 |
| unknown | 📝 | | |

3. **Session-Level Aggregation:** For chat sessions, the system aggregates all user messages in a session and re-analyzes the combined text to determine the overall session emotion, which is stored in `chat_sessions.session_emotion` and displayed as a session icon in the UI.

---

## 4.4 System Components Interaction Operations

This section describes the detailed interaction workflows between all system components for each major operation in MindCare.

### 4.4.1 User Authentication Flow

The authentication process involves three components: the Flutter app, Firebase Authentication, and the FastAPI backend.

```mermaid
sequenceDiagram
    participant U as User
    participant App as Flutter App
    participant FB as Firebase Auth
    participant API as FastAPI Backend
    participant DB as PostgreSQL

    U->>App: Enter email & password
    App->>FB: signInWithEmailAndPassword()
    FB-->>App: Firebase User object + ID Token (JWT)
    App->>App: Store auth state via StreamBuilder
    App->>API: POST /users {firebase_uid, email, name}<br/>Header: Authorization: Bearer <JWT>
    API->>API: dependencies.py: verify_id_token(JWT)
    API->>DB: SELECT * FROM users WHERE firebase_uid = ?
    alt User exists
        DB-->>API: Existing user record
    else User is new
        API->>DB: INSERT INTO users (firebase_uid, email, name)
        DB-->>API: New user record
    end
    API-->>App: 200 OK {user data}
    App->>App: Navigate to HomeScreen
```

**Figure 4.4: User Authentication Sequence Diagram**

**Key Implementation Details:**
- The Flutter `main.dart` uses `StreamBuilder<User?>` on `FirebaseAuth.instance.authStateChanges()` to reactively switch between `WelcomeScreen` (unauthenticated) and `HomeScreen` (authenticated).
- The backend's `dependencies.py` uses `firebase_admin.auth.verify_id_token()` to verify the RS256-signed JWT, extracting the `uid` claim.
- The `/users` endpoint is idempotent: if the user already exists, it returns the existing record without creating a duplicate.

### 4.4.2 AI Chat with RAG Streaming Flow

This is the most complex interaction in the system, involving all components simultaneously:

```mermaid
sequenceDiagram
    participant U as Flutter App
    participant API as FastAPI Backend
    participant BERT as EmotionAnalyzer
    participant EMB as Gemini Embedding API
    participant PG as PostgreSQL + pgvector
    participant LLM as Gemini 2.5 Flash

    U->>API: POST /chat/stream {user_message, session_id}<br/>Authorization: Bearer <JWT>
    API->>API: Verify JWT → get firebase_uid
    API->>API: Check sensitive keywords (crisis detection)

    alt Crisis detected
        API-->>U: SSE: {"status": "alert", "text": "crisis resources..."}
    end

    API->>PG: Load chat history for session
    PG-->>API: Previous messages list
    API->>API: Build context query (last 2 msgs + current)

    API->>EMB: embed_content(context_query)
    EMB-->>API: 768-dim vector

    API->>PG: SELECT FROM knowledge_cards<br/>ORDER BY embedding <=> user_vector LIMIT 3
    PG-->>API: Top 3 strategies with distances

    API->>API: Apply threshold filtering (0.25 / 0.40)
    API->>API: Construct system prompt with strategies

    API->>PG: INSERT user message into chat_messages
    API->>BERT: Analyze all session user messages
    BERT-->>API: Dominant emotion + emoji
    API->>PG: UPDATE chat_sessions SET session_emotion

    API->>LLM: generate_content(prompt + history, stream=True)
    loop For each chunk
        LLM-->>API: Text chunk
        API-->>U: SSE: {"type": "chunk", "content": "..."}
    end

    API->>PG: INSERT bot reply into chat_messages
    API-->>U: SSE: [DONE]
```

**Figure 4.5: AI Chat with RAG Streaming Sequence Diagram**

**Key Implementation Details:**
- **Crisis Detection:** Before any AI processing, the system checks for sensitive keywords (suicidal ideation, self-harm) using `utils.check_sensitive()`. If detected, the system immediately returns crisis hotline resources and bypasses the AI.
- **Streaming via SSE:** The response uses `StreamingResponse` with `media_type="text/event-stream"`. Each chunk is formatted as `data: {JSON}\n\n`. The Flutter client parses these chunks incrementally to display the AI response in real-time.
- **Session ID Sync:** The first SSE event sent is `{"type": "id", "session_id": N}` to ensure the frontend knows which session the messages belong to (important when auto-creating sessions).
- **Multilingual Support:** The system uses `langdetect` to detect the user's language and adjusts the system prompt accordingly (Chinese or English).

### 4.4.3 Diary Creation with Emotion Analysis Flow

```mermaid
sequenceDiagram
    participant U as Flutter App
    participant API as FastAPI Backend
    participant BERT as EmotionAnalyzer
    participant DB as PostgreSQL

    U->>API: POST /diaries {title, content, mood, date}
    API->>API: Verify JWT → get user
    API->>BERT: analyze(diary.content)
    BERT-->>API: {"dominant_emotion": "sadness", ...}
    API->>API: Map emotion → emoji (sadness → 😢)
    API->>API: Override diary.mood with auto-detected emoji
    API->>DB: Check if diary exists for same date
    alt Diary exists for this date
        API->>DB: UPDATE diaries SET content, mood, ...
    else New diary
        API->>DB: INSERT INTO diaries
    end
    DB-->>API: Diary record
    API-->>U: 200 OK {diary with auto-detected mood emoji}
```

**Figure 4.6: Diary Creation Sequence Diagram**

**Key Design Decision:** The `mood` field in the diary is always overridden by the backend's AI-detected emotion, regardless of what the user selects on the frontend. This ensures that the mood tracking charts reflect objective sentiment analysis rather than subjective user input, providing more accurate long-term emotional trend data.

### 4.4.4 Mood Analytics and Trend Analysis Flow

```mermaid
sequenceDiagram
    participant U as Flutter App
    participant API as FastAPI Backend
    participant DB as PostgreSQL
    participant AI as Gemini 1.5 Flash

    U->>API: GET /mood/daily-summary?days=14
    API->>API: Verify JWT → get user
    API->>DB: Query diaries for past 14 days
    API->>DB: Query chat_sessions for past 14 days
    DB-->>API: Diary entries + Chat sessions
    API->>API: Merge data by date (diary emoji + chat emotion)
    API->>API: Calculate activity streak

    alt Has diary text content
        API->>AI: Analyze diary corpus for trends
        AI-->>API: {overall_trend, recommendations, triggers}
    else Only emoji data
        API->>API: Calculate trend from emotion distribution
    end

    API-->>U: {entries[], overall_trend, recommendations, triggers, streak}
```

**Figure 4.7: Mood Analytics Sequence Diagram**

### 4.4.5 WHO-5 Well-Being Assessment Flow

```mermaid
sequenceDiagram
    participant U as Flutter App
    participant API as FastAPI Backend
    participant DB as PostgreSQL

    U->>U: User answers 5 questions (score 0-5 each)
    U->>U: Calculate total score (0-25)
    U->>API: POST /assessments/who5 {score, answers: [s1,s2,s3,s4,s5]}
    API->>API: Verify JWT → get user
    API->>DB: INSERT INTO who5_assessments
    DB-->>API: Assessment record
    API-->>U: 200 OK {id, score, answers, created_at}

    Note over U: Later, viewing history...
    U->>API: GET /assessments/who5/history?limit=10
    API->>DB: SELECT FROM who5_assessments ORDER BY created_at DESC
    DB-->>API: Assessment history list
    API-->>U: [{score, answers, created_at}, ...]
```

**Figure 4.8: WHO-5 Assessment Sequence Diagram**

### 4.4.6 Application Startup and Initialization Flow

The following describes the complete system startup sequence:

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant DC as Docker Compose
    participant PG as PostgreSQL Container
    participant API as FastAPI Container
    participant FB as Firebase Admin SDK
    participant BERT as EmotionAnalyzer

    Dev->>DC: docker-compose up --build -d
    DC->>PG: Start PostgreSQL 15 + pgvector
    PG->>PG: Health check: pg_isready
    PG-->>DC: Healthy ✓

    DC->>API: Start FastAPI container
    API->>API: Load .env (GEMINI_API_KEY, DATABASE_URL)
    API->>PG: CREATE EXTENSION IF NOT EXISTS vector
    API->>PG: CREATE ALL TABLES (SQLAlchemy metadata)
    API->>FB: Initialize Firebase Admin with serviceAccountKey.json
    API->>BERT: Load EmotionAnalyzer model (~250MB)
    BERT-->>API: Model ready ✓
    API->>API: Register routers & middleware
    API->>API: Start Uvicorn on 0.0.0.0:8000
    API-->>Dev: Server ready at http://localhost:8000

    Note over Dev: Frontend setup (separate terminal)
    Dev->>Dev: cd frondend && flutter pub get
    Dev->>Dev: flutter run (or flutter build apk --release)
```

**Figure 4.9: System Startup Sequence Diagram**

### 4.4.7 Steps to Compile and Deploy the Complete System

To fully rebuild and deploy MindCare, follow these steps:

**Step 1: Prerequisites**
- Install Docker Desktop and Docker Compose
- Install Flutter SDK (≥ 3.19) and Android Studio
- Obtain a Google Gemini API key from Google AI Studio
- Create a Firebase project and download `google-services.json` (Android) and `serviceAccountKey.json` (backend)

**Step 2: Backend Deployment**
```bash
# Clone the repository
git clone <repository_url>
cd mentalhealth_app

# Configure environment variables
cp backend/.env.example backend/.env
# Edit .env: set GEMINI_API_KEY=<your_key>

# Start the backend infrastructure
docker-compose up --build -d

# Verify the backend is running
curl http://localhost:8000/health

# (Optional) Initialize the RAG knowledge base
docker exec -it <api_container> python init_knowledge.py
```

**Step 3: Frontend Build and Deployment**
```bash
cd frondend

# Install dependencies
flutter pub get

# Configure Firebase
# Place google-services.json in android/app/
# Ensure firebase_options.dart matches your Firebase project

# Run in development mode
flutter run

# Build release APK for Android
flutter build apk --release

# The APK will be at: build/app/outputs/flutter-apk/app-release.apk
# Transfer to phone via USB or upload to Google Play Console

# Build for iOS (requires macOS + Xcode)
flutter build ios --release
```

**Step 4: Verification**
- Access `http://localhost:8000/docs` to view the auto-generated Swagger API documentation
- Register a new account in the Flutter app
- Test the AI chat, diary creation, and mood tracking features
- Verify that emotion emojis are auto-assigned to diary entries
