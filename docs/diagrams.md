# Project Documentation: MindCare Architecture & Diagrams

This document provides a high-level overview of the MindCare system architecture and behavioral models.

## 1. System Architecture Diagram

The system follows a modern client-server architecture with integrated AI services.

```mermaid
graph TD
    subgraph "Client Side (Flutter)"
        App["MindCare Mobile App"]
        Provider["Provider (State Management)"]
        UI["UI Components (Glassmorphism)"]
    end

    subgraph "Cloud / Authentication"
        Firebase["Firebase Auth"]
    end

    subgraph "Backend Services (FastAPI)"
        API["FastAPI Server"]
        AuthMiddleware["Auth Middleware (JWT/Firebase)"]
        Router["Routers (Chat, Diary, Mood, Assessment)"]
        CRUD["CRUD Logic (SQLAlchemy)"]
    end

    subgraph "AI Engine"
        Gemini["Google Gemini AI API"]
    end

    subgraph "Data Storage"
        DB[("PostgreSQL + pgvector")]
    end

    App <--> Firebase
    App <--> AuthMiddleware
    AuthMiddleware --> Router
    Router --> CRUD
    CRUD <--> DB
    Router <--> Gemini
    App --- UI
    UI --- Provider
```

---

## 2. Use Case Diagram

### Use Case Diagram
```mermaid
usecaseDiagram
    actor "User" as U
    actor "Firebase Auth" as FA
    actor "Gemini AI" as GA

    package "MindCare App" {
        usecase "Register / Login" as UC1
        usecase "Write / Edit Diary" as UC2
        usecase "Chat with AI Counselor" as UC3
        usecase "Take WHO-5 Well-being Test" as UC4
        usecase "View Mood Analytics" as UC5
        usecase "Get AI Recommendations" as UC6
    }

    U --> UC1
    U --> UC2
    U --> UC3
    U --> UC4
    U --> UC5
    
    UC1 -- FA
    UC3 -- GA
    UC2 -- GA : "Emotion Analysis"
    UC6 -- GA
    UC5 -- GA : "Trend Analysis"
```

### Use Case Descriptions

| Use Case | Description |
| :--- | :--- |
| **UC1: Register/Login** | User authenticates via Firebase. The app syncs user data with the backend DB. |
| **UC2: Write Diary** | User records their daily thoughts. The AI analyzes the text to detect the primary emotion. |
| **UC3: AI Chat** | User engages in a therapeutic conversation with a Gemini-powered chatbot. |
| **UC4: WHO-5 Test** | User answers 5 questions to measure psychological well-being. Results are stored and tracked. |
| **UC5: Mood Analytics** | User views a visual chart of their emotional trends over time. |
| **UC6: AI Insights** | The system generates personalized suggestions based on diary entries and chat history. |

---

## 3. Activity Diagram (WHO-5 Assessment Workflow)

This diagram shows the logic flow when a user takes the well-being test.

```mermaid
stateDiagram-v2
    [*] --> StartTest: Click "Take Test"
    StartTest --> ShowQuestion: Initialize Answers List
    
    state ShowQuestion {
        [*] --> DisplayQuestion
        DisplayQuestion --> SelectOption: User clicks 0-5
        SelectOption --> NextQuestion: Click "NEXT"
        NextQuestion --> DisplayQuestion: If current < 5
    }

    ShowQuestion --> CalculateScore: Last Question Finished
    CalculateScore --> API_Submit: Total Score = Sum(Answers)
    API_Submit --> SaveToDB: Backend creates record
    SaveToDB --> ShowResult: Return Success
    ShowResult --> UpdateHome: Close Dialog
    UpdateHome --> [*]
```
