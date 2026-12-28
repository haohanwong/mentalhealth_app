# MindCare: AI-Powered Mental Health Companion

## 1. Project Overview
**MindCare** is a next-generation mental health assistant designed to provide users with a safe, private, and intelligent space for emotional reflection and support. By combining modern psychological methodologies with state-of-the-art Generative AI, MindCare helps users track their emotional well-being, gain deep self-insights, and receive immediate therapeutic support.

---

## 2. Core Features

### 🧠 AI-Enhanced Journaling (Diary)
Unlike traditional diaries, MindCare's journal isn't just a place to write; it's a place to be heard. 
- **Sentiment Analysis**: Every entry is automatically analyzed by AI to detect primary emotions (e.g., Joy, Sadness, Anxiety).
- **Emoji Mapping**: AI assigns appropriate emojis to entries based on the emotional context.
- **Smart Summaries**: The system provides weekly summaries of your written thoughts, highlighting recurring themes.

### 💬 Real-time AI Counseling (Chat)
A private, 24/7 AI-powered counselor available for immediate emotional support.
- **Empathetic Dialog**: Powered by **Google Gemini 1.5 Flash**, the chatbot is tuned for psychological support, offering empathy and active listening.
- **Contextual Awareness**: The AI can reference your recent emotional state (with permission) to provide more personalized guidance.
- **Safety Safeguards**: Built-in mechanisms to detect high-stress signals and provide appropriate resources.

### 📊 Mood Tracker & Analytics
Visualizing the invisible. MindCare turns complex emotional data into actionable insights.
- **Mood Sparklines**: A 7-day visual "Mental Pulse" showing emotional fluctuations.
- **Trigger Identification**: AI identifies potential "Triggers" (e.g., Work Stress, Sleep quality) by analyzing the correlation between your activities and your mood.
- **Wellness Score**: A dynamic circular metric that represents your overall psychological health.

### 📋 WHO-5 Well-being Assessment
Integrating professional clinical standards.
- **Standardized Screening**: Implements the World Health Organization-Five Well-Being Index (WHO-5).
- **Progress Tracking**: Users can take the test periodically to see how their well-being evolves.
- **Score Interpretation**: Immediate feedback based on scores, helping users understand when they might need professional intervention.

---

## 3. Technical Architecture

MindCare is built on a robust, scalable full-stack architecture:

- **Frontend (Flutter)**: A cross-platform mobile application utilizing a **Premium Glassmorphism Design System**. It provides a "breathable" and modern UI that feels calm and interactive.
- **Backend (FastAPI)**: A high-performance Python-based asynchronous API that handles data orchestration, user management, and AI integration.
- **AI Engine (Google Gemini)**: Leverages LLMs for natural language understanding, sentiment extraction, and personalized recommendation generation.
- **Database (PostgreSQL + pgvector)**: Stores structured user data and utilizes vector embeddings for semantic search and pattern matching.
- **Authentication (Firebase)**: Secure, industry-standard identity management for user accounts.

---

## 4. Design Philosophy
MindCare focuses on **Emotional Design**:
- **Aesthetics**: Uses vibrant yet soothing color palettes, subtle blurs, and smooth micro-animations to reduce user anxiety.
- **Accessibility**: Simple navigation with a floating bottom bar and quick-action buttons.
- **Privacy First**: Data is encrypted and managed with strict user-centric permissions.

---

## 5. Development Status
MindCare is currently in its **Version 2.x** phase, having successfully integrated clinical assessments (WHO-5) and advanced AI trend analysis. Future updates aim to include mindfulness breathing exercises and community-based (anonymous) support groups.
