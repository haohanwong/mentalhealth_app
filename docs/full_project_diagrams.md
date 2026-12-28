# MindCare: Full Project Technical Documentation

This document describes the complete architecture and logic of the MindCare mental health application.

---

## 1. System Architecture (High Level)
The project utilizes a decoupled architecture to ensure scalability and integration with AI services.

```mermaid
graph LR
    subgraph "Frontend Layer (Flutter SDK)"
        UI["Visual UI (Material + Glassmorphism)"]
        State["State Management (Provider)"]
        Service["API Services (http package)"]
    end

    subgraph "Security Layer"
        Firebase["Firebase Authentication"]
    end

    subgraph "Backend Layer (FastAPI / Python)"
        API["FastAPI App"]
        Middleware["Bearer Token Validation"]
        Routers["Business Logic (Diary, Chat, Mood, WHO-5)"]
        ORM["SQLAlchemy ORM"]
    end

    subgraph "Intelligence & Data"
        Gemini["Google Gemini 1.5 Flash (LLM)"]
        Postgres[("PostgreSQL (Data Persistence)")]
        Vector["pgvector (Semantic Search)"]
    end

    UI --> State
    State --> Service
    Service <--> Firebase
    Service <--> Middleware
    Middleware --> Routers
    Routers --> ORM
    ORM <--> Postgres
    ORM <--> Vector
    Routers <--> Gemini
```

---

## 2. Comprehensive Use Case Diagram
Defining all available interactions for the primary User.

```mermaid
usecaseDiagram
    actor "Registered User" as U
    actor "System / AI" as S

    package "MindCare Platform" {
        usecase "Login / Sign Up" as UC1
        usecase "Manage Daily Journal (CRUD)" as UC2
        usecase "Real-time AI Chat" as UC3
        usecase "Mood Trend Tracking" as UC4
        usecase "Well-being Assessment (WHO-5)" as UC5
        usecase "View AI Emotional Insights" as UC6
        usecase "System Settings (Dark Mode/Profile)" as UC7
    }

    U --> UC1
    U --> UC2
    U --> UC3
    U --> UC4
    U --> UC5
    U --> UC7
    
    UC2 -- S : "Automated Sentiment Extraction"
    UC3 -- S : "Counseling Dialog Generation"
    UC6 -- S : "Pattern Detection & Trigger Analysis"
```

---

## 3. Main Application Activity Flow
The lifecycle of a typical user session.

```mermaid
activityDiagram
    start
    :User Launches App;
    if (Authenticated?) then (No)
        :Navigate to Welcome/Login;
        :Firebase Authentication;
    else (Yes)
        :Fetch Dashboard Data;
    end
    :Display Home Dashboard;
    fork
        :Write Journal;
        :AI Analyzes Emotion;
    fork again
        :Open AI Chat;
        :Interactive Counseling;
    fork again
        :View Statistics;
        :Visualize Mood Trends;
    fork again
        :WHO-5 Test;
        :Score Well-being;
    end fork
    :Update User Insights;
    :Sync to Database;
    stop
```

---

## 4. Sequence Diagram: Diary Analysis Workflow
How the system processes a user's diary entry using AI.

```mermaid
sequenceDiagram
    autonumber
    participant U as User
    participant F as Flutter App
    participant B as FastAPI Backend
    participant G as Gemini AI
    participant D as PostgreSQL

    U->>F: Save New Diary Entry
    F->>B: POST /diaries (JSON Content)
    B->>D: Insert Raw Diary Record
    B->>G: Request Sentiment Analysis (Text)
    G-->>B: Return Emotion Score & Emoji
    B->>D: Update Diary with Sentiment Data
    B->>G: Request Trigger Analysis (Aggregated Data)
    G-->>B: Return Patterns/Recommendations
    B-->>F: Success Response + Insight Data
    F->>U: Show "Analysis Complete" & Updated UI
```

---

## 5. Technology Stack Summary

| Layer | Technology | Purpose |
| :--- | :--- | :--- |
| **Frontend** | Flutter, Provider, fl_chart | Cross-platform UI & State management |
| **Backend** | Python, FastAPI, Uvicorn | High-performance Async API |
| **Database** | PostgreSQL, pgvector | Structured data & Vector embeddings |
| **AI / ML** | Google Gemini API | Natural Language Understanding & Generation |
| **Auth** | Firebase Auth | Secure identity management |
| **Infrastructure**| Docker, Docker Compose | Containerized deployment |
