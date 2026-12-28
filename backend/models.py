from sqlalchemy import Column, Integer, String, Text, DateTime, ForeignKey, Float, JSON, Boolean
from sqlalchemy.orm import relationship
from pgvector.sqlalchemy import Vector
from database import Base
import datetime

class KnowledgeCard(Base):
    __tablename__ = "knowledge_cards"

    id = Column(Integer, primary_key=True, index=True)
    category = Column(String, index=True)
    scenario = Column(Text)
    strategy = Column(Text)
    source = Column(String, nullable=True)          # e.g., 'CBT', 'DBT'
    evidence_level = Column(String, nullable=True)  # e.g., 'High', 'Moderate'
    # Dimension 3072 matches gemini-embedding-001 output.
    # A fixed dimension is required for the HNSW index.
    embedding = Column(Vector(3072))

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    firebase_uid = Column(String, unique=True, index=True)
    email = Column(String, unique=True, index=True)
    name = Column(String)
    created_at = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc))

    diaries = relationship("Diary", back_populates="owner", cascade="all, delete-orphan")
    chat_sessions = relationship("ChatSession", back_populates="user", cascade="all, delete-orphan")
    who5_assessments = relationship("WHO5Assessment", back_populates="user", cascade="all, delete-orphan")

class Diary(Base) :
    __tablename__ = "diaries"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"))
    title = Column(String)
    content = Column(Text)
    mood = Column(String)
    weather = Column(String)
    date = Column(DateTime)
    created_at = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc))
    updated_at = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc), onupdate=lambda: datetime.datetime.now(datetime.timezone.utc))

    owner = relationship("User", back_populates="diaries")

class ChatSession(Base):
    __tablename__ = "chat_sessions"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"))
    created_at = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc))
    last_message_at = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc))
    message_count = Column(Integer, default=0)
    is_active = Column(Boolean, default=True)
    session_date = Column(DateTime)
    session_emotion = Column(String, nullable=True)   # e.g. 'sadness', 'joy'
    session_emoji = Column(String, nullable=True)     # e.g. '😢', '😊'
    last_message_preview = Column(String, nullable=True)
    summary = Column(Text, nullable=True)             # AI-generated summary for long-term memory

    user = relationship("User", back_populates="chat_sessions")
    messages = relationship("ChatMessage", back_populates="session")

class ChatMessage(Base):
    __tablename__ = "chat_messages"

    id = Column(Integer, primary_key=True, index=True)
    session_id = Column(Integer, ForeignKey("chat_sessions.id"))
    sender = Column(String) # "user" or "bot"
    text = Column(Text)
    timestamp = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc))
    is_welcome = Column(Boolean, default=False)
    is_error = Column(Boolean, default=False)

    session = relationship("ChatSession", back_populates="messages")

class WHO5Assessment(Base):
    __tablename__ = "who5_assessments"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"))
    score = Column(Integer)  # Total score (0-25)
    answers = Column(JSON)   # List of answers [score1, score2, score3, score4, score5]
    created_at = Column(DateTime, default=lambda: datetime.datetime.now(datetime.timezone.utc))

    user = relationship("User", back_populates="who5_assessments")
