from sqlalchemy.orm import Session
import models, schemas
from datetime import datetime, timezone

# User operations
def get_user_by_firebase_uid(db: Session, firebase_uid: str):
    return db.query(models.User).filter(models.User.firebase_uid == firebase_uid).first()

def create_user(db: Session, user: schemas.UserCreate):
    db_user = models.User(
        firebase_uid=user.firebase_uid,
        email=user.email,
        name=user.name
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user

# Diary operations
def get_user_diaries(db: Session, user_id: int, skip: int = 0, limit: int = 100):
    return db.query(models.Diary).filter(models.Diary.user_id == user_id).offset(skip).limit(limit).all()

def create_user_diary(db: Session, diary: schemas.DiaryCreate, user_id: int):
    db_diary = models.Diary(**diary.dict(), user_id=user_id)
    db.add(db_diary)
    db.commit()
    db.refresh(db_diary)
    return db_diary

def delete_diary(db: Session, diary_id: int, user_id: int):
    db_diary = db.query(models.Diary).filter(models.Diary.id == diary_id, models.Diary.user_id == user_id).first()
    if db_diary:
        db.delete(db_diary)
        db.commit()
    return db_diary

def update_user_diary(db: Session, diary_id: int, diary_update: schemas.DiaryCreate, user_id: int):
    db_diary = db.query(models.Diary).filter(models.Diary.id == diary_id, models.Diary.user_id == user_id).first()
    if db_diary:
        db_diary.title = diary_update.title
        db_diary.content = diary_update.content
        db_diary.mood = diary_update.mood
        db_diary.weather = diary_update.weather
        db_diary.date = diary_update.date
        from datetime import datetime
        db_diary.updated_at = datetime.now(timezone.utc)
        db.commit()
        db.refresh(db_diary)
    return db_diary

# Chat operations
def create_chat_session(db: Session, user_id: int, session_date: datetime):
    db_session = models.ChatSession(user_id=user_id, session_date=session_date)
    db.add(db_session)
    db.commit()
    db.refresh(db_session)
    return db_session

def get_today_session(db: Session, user_id: int, session_date: datetime):
    return db.query(models.ChatSession).filter(
        models.ChatSession.user_id == user_id,
        models.ChatSession.session_date == session_date
    ).first()

def add_chat_message(db: Session, session_id: int, message: schemas.ChatMessageCreate):
    # Update session stats
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id).first()
    if session:
        session.last_message_at = datetime.now(timezone.utc)
        session.message_count += 1
        # Limit preview length
        session.last_message_preview = message.text[:100] + ("..." if len(message.text) > 100 else "")
    
    db_message = models.ChatMessage(**message.dict(), session_id=session_id)
    db.add(db_message)
    db.commit()
    db.refresh(db_message)
    return db_message

def get_session_messages(db: Session, session_id: int):
    return db.query(models.ChatMessage).filter(models.ChatMessage.session_id == session_id).order_by(models.ChatMessage.timestamp).all()

def get_user_chat_sessions(db: Session, user_id: int):
    return db.query(models.ChatSession).filter(models.ChatSession.user_id == user_id).order_by(models.ChatSession.last_message_at.desc()).all()

def delete_chat_session(db: Session, session_id: int, user_id: int):
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id, models.ChatSession.user_id == user_id).first()
    if session:
        # Delete messages first
        db.query(models.ChatMessage).filter(models.ChatMessage.session_id == session_id).delete()
        db.delete(session)
        db.commit()
        return True
    return False

def update_session_emotion(db: Session, session_id: int, emotion: str, emoji: str):
    """Update the aggregated emotion label and emoji for a chat session."""
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id).first()
    if session:
        session.session_emotion = emotion
        session.session_emoji = emoji
        db.commit()

def delete_user_entirely(db: Session, firebase_uid: str):
    """删除用户及其所有关联数据 (依赖 models 的 cascade)"""
    user = db.query(models.User).filter(models.User.firebase_uid == firebase_uid).first()
    if user:
        db.delete(user)
        db.commit()
        return True
    return False

# WHO-5 Assessment operations
def create_who5_assessment(db: Session, assessment: schemas.WHO5AssessmentCreate, user_id: int):
    db_assessment = models.WHO5Assessment(**assessment.dict(), user_id=user_id)
    db.add(db_assessment)
    db.commit()
    db.refresh(db_assessment)
    return db_assessment

def get_user_who5_history(db: Session, user_id: int, limit: int = 10):
    return db.query(models.WHO5Assessment).filter(models.WHO5Assessment.user_id == user_id).order_by(models.WHO5Assessment.created_at.desc()).limit(limit).all()

def get_latest_who5_assessment(db: Session, user_id: int):
    return db.query(models.WHO5Assessment).filter(models.WHO5Assessment.user_id == user_id).order_by(models.WHO5Assessment.created_at.desc()).first()

# Session Memory operations
def update_session_summary(db: Session, session_id: int, summary: str):
    """Persist an AI-generated summary on a completed session for long-term memory."""
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id).first()
    if session:
        session.summary = summary
        db.commit()
    return session

def get_recent_session_summaries(db: Session, user_id: int, exclude_session_id: int, limit: int = 3):
    """Fetch the most recent summarized sessions for memory injection."""
    return (
        db.query(models.ChatSession)
        .filter(
            models.ChatSession.user_id == user_id,
            models.ChatSession.id != exclude_session_id,
            models.ChatSession.summary.isnot(None),
            models.ChatSession.summary != ""
        )
        .order_by(models.ChatSession.session_date.desc())
        .limit(limit)
        .all()
    )

def get_latest_unsummarized_session(db: Session, user_id: int, exclude_session_id: int):
    """Return the most recent session that has user messages but no summary yet."""
    return (
        db.query(models.ChatSession)
        .filter(
            models.ChatSession.user_id == user_id,
            models.ChatSession.id != exclude_session_id,
            models.ChatSession.summary.is_(None),
            models.ChatSession.message_count > 0
        )
        .order_by(models.ChatSession.session_date.desc())
        .first()
    )
