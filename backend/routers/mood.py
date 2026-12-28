from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import datetime, timedelta, date as py_date
from dependencies import get_db, get_current_user_uid
import crud, models
from pydantic import BaseModel
import logging
import json
import os
import hashlib
import time
import google.generativeai as genai

# Simple in-memory cache for AI summaries
_ai_summary_cache = {}

# Reuse the Gemini Initialization logic
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))

router = APIRouter()


class DailyMoodEntry(BaseModel):
    date: str                          # e.g. "2026-04-25"
    diary_emoji: Optional[str] = None  # e.g. "😢" from diary.mood
    diary_emotion: Optional[str] = None # e.g. the raw mood label stored
    chat_emoji: Optional[str] = None   # e.g. "😊" from session_emoji
    chat_emotion: Optional[str] = None # e.g. "joy" from session_emotion
    weather: Optional[str] = None      # e.g. "Sunny"
    diary_content: Optional[str] = None # Full text of the primary diary for this day
    diary_count: int = 0               # number of diary entries that day
    chat_message_count: int = 0        # number of chat messages that day


class MoodSummaryResponse(BaseModel):
    status: str
    entries: List[DailyMoodEntry]
    total_days: int
    overall_trend: str = "Not enough data to analyze trends"
    recommendations: List[str] = []
    triggers: List[str] = []
    current_streak: int = 0
    weather_correlation: dict = {}  # e.g. {"Sunny": 8.5, "Rainy": 4.2}
    previous_period_stats: dict = {} # e.g. {"avg_intensity": 6.5, "pos_ratio": 0.6}
    word_cloud: List[dict] = []     # e.g. [{"text": "Work", "value": 10, "sentiment": "negative"}]


EMOJI_TO_LABEL = {
    "😊": "joy", "😢": "sadness", "😠": "anger",
    "😨": "fear", "😲": "surprise", "❤️": "love",
    "😌": "PEACE", "🌧️": "MELANCHOLY", "🥲": "BITTERSWEET",
    "🕰️": "NOSTALGIA", "😮‍💨": "RELIEF", "🤔": "UNCERTAINTY",
    "📝": "unknown"
}


@router.get("/mood/daily-summary", response_model=MoodSummaryResponse)
def get_daily_mood_summary(
    days: int = 14,
    db: Session = Depends(get_db),
    firebase_uid: str = Depends(get_current_user_uid)
):
    """
    Returns a merged daily mood summary for the past N days,
    combining data from diary entries and chat sessions.
    """
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # Let's just use a fixed 15 day window to be safe and cover all timezones
    # [1] Pre-calculate Ranges for Comparison
    today_utc = datetime.utcnow().date()
    start_date = today_utc - timedelta(days=days - 1)
    
    # We fetch 2x the days to compare current vs previous period
    extended_start_date = today_utc - timedelta(days=(days * 2) - 1)
    
    start_dt = datetime.combine(extended_start_date, datetime.min.time())
    end_dt = datetime.combine(today_utc + timedelta(days=1), datetime.max.time())

    # Query diaries and sessions in extended range
    diaries = db.query(models.Diary).filter(
        models.Diary.user_id == user.id,
        models.Diary.date >= start_dt,
        models.Diary.date <= end_dt
    ).all()

    sessions = db.query(models.ChatSession).filter(
        models.ChatSession.user_id == user.id,
        models.ChatSession.session_date >= start_dt,
        models.ChatSession.session_date <= end_dt
    ).all()

    # Map for easy lookup
    diary_map = {}
    for d in diaries:
        date_key = d.date.strftime("%Y-%m-%d")
        diary_map.setdefault(date_key, []).append(d)

    session_map = {}
    for s in sessions:
        if s.session_date:
            date_key = s.session_date.strftime("%Y-%m-%d")
            session_map.setdefault(date_key, []).append(s)

    # [2] Build entries and calculate stats
    entries: List[DailyMoodEntry] = []
    
    def get_score(emotion_label):
        if not emotion_label: return 5
        pos = ["joy", "love", "PEACE", "RELIEF", "😊", "❤️", "😌"]
        neg = ["sadness", "anger", "fear", "MELANCHOLY", "😢", "😠", "😨", "🌧️"]
        if emotion_label in pos: return 8
        if emotion_label in neg: return 3
        return 5

    weather_stats = {} # {weather: [scores]}
    curr_period_scores = []
    prev_period_scores = []
    
    for i in range(days * 2):
        day = extended_start_date + timedelta(days=i)
        date_key = day.strftime("%Y-%m-%d")
        is_current = i >= days
        
        d_list = diary_map.get(date_key, [])
        s_list = session_map.get(date_key, [])
        
        # Get primary mood and weather for the day
        d_emoji = d_list[-1].mood if d_list else None
        d_weather = d_list[-1].weather if d_list else None
        s_emoji = s_list[-1].session_emoji if s_list else None
        s_emotion = s_list[-1].session_emotion if s_list else None
        
        score = get_score(s_emotion or d_emoji)
        if is_current:
            curr_period_scores.append(score)
            if d_weather:
                weather_stats.setdefault(d_weather, []).append(score)
            
            # Only add to 'entries' for the current period requested
            entries.append(DailyMoodEntry(
                date=date_key,
                diary_emoji=d_emoji,
                diary_emotion=EMOJI_TO_LABEL.get(d_emoji, d_emoji) if d_emoji else None,
                chat_emoji=s_emoji,
                chat_emotion=s_emotion,
                weather=d_weather,
                diary_content=d_list[-1].content if d_list else None,
                diary_count=len(d_list),
                chat_message_count=sum(s.message_count or 0 for s in s_list)
            ))
        else:
            prev_period_scores.append(score)

    entries.reverse()

    # [3] Weather Correlation
    weather_correlation = {w: sum(s)/len(s) for w, s in weather_stats.items()}

    # [4] Period Comparison
    curr_avg = sum(curr_period_scores)/len(curr_period_scores) if curr_period_scores else 0
    prev_avg = sum(prev_period_scores)/len(prev_period_scores) if prev_period_scores else 0
    prev_stats = {
        "avg_score": curr_avg,
        "score_change": ((curr_avg - prev_avg) / prev_avg * 100) if prev_avg > 0 else 0,
        "prev_avg": prev_avg
    }

    # [5] AI Insights & Word Cloud
    text_corpus = []
    for d in diaries:
        if d.content and d.date.date() >= start_date:
            text_corpus.append(f"Diary: {d.content}")
    for s in sessions:
        if s.session_emotion and s.session_date and s.session_date.date() >= start_date:
             text_corpus.append(f"AI Chat detected emotion: {s.session_emotion}")

    overall_trend = "Stable"
    recommendations = ["Keep logging to see insights!"]
    triggers = []
    word_cloud = []

    if text_corpus:
        corpus_str = " | ".join(text_corpus)[:3000]
        corpus_hash = hashlib.md5(corpus_str.encode('utf-8')).hexdigest()
        
        cached_data = _ai_summary_cache.get(corpus_hash)
        if cached_data and time.time() - cached_data['time'] < 3600: # 1 hour TTL
            overall_trend = cached_data['overall_trend']
            recommendations = cached_data['recommendations']
            triggers = cached_data['triggers']
            word_cloud = cached_data['word_cloud']
        else:
            try:
                prompt = (
                    "You are a compassionate psychological analyzer. Analyze these records from the user's past period:\n"
                    f"{corpus_str}\n\n"
                    "Provide a JSON object with:\n"
                    "1. 'overall_trend': A single sentence that reflects the user's predominant emotional tone (e.g., consistently low, improving, fluctuating, or positive). Be empathetic and realistic.\n"
                    "2. 'recommendations': A list of 3 short, actionable psychological advice.\n"
                    "3. 'triggers': A list of 1-3 core triggers extracted from text.\n"
                    "4. 'word_cloud': 5-8 significant keywords as list of objects {text: string, value: int, sentiment: 'positive'|'negative'|'neutral'}.\n"
                    "Output raw JSON."
                )
                model = genai.GenerativeModel("gemini-2.5-flash")
                response = model.generate_content(prompt)
                result = json.loads(response.text.replace("```json", "").replace("```", "").strip())
                
                overall_trend = result.get("overall_trend", "Your mood journey is being observed.")
                
                recommendations = result.get("recommendations", [])
                if isinstance(recommendations, str):
                    recommendations = [recommendations]
                recommendations = recommendations[:3] if isinstance(recommendations, list) else []
                
                triggers = result.get("triggers", [])
                if isinstance(triggers, str):
                    if triggers.lower().strip().startswith("no "):
                        triggers = []
                    else:
                        triggers = [triggers]
                triggers = triggers[:3] if isinstance(triggers, list) else []
                
                word_cloud = result.get("word_cloud", [])
                if not isinstance(word_cloud, list):
                    word_cloud = []
                    
                _ai_summary_cache[corpus_hash] = {
                    'time': time.time(),
                    'overall_trend': overall_trend,
                    'recommendations': recommendations,
                    'triggers': triggers,
                    'word_cloud': word_cloud
                }
            except Exception as e:
                logging.error(f"Gemini Analysis Error: {e}")
                text_corpus = [] # Trigger fallback

    if not text_corpus:
        # Fallback to quantitative analysis
        if not curr_period_scores:
            overall_trend = "Start your journey by logging your first mood! ✨"
            recommendations = ["Write a diary entry", "Chat with MindCare AI", "Try the WHO-5 assessment"]
        else:
            avg = sum(curr_period_scores)/len(curr_period_scores)
            variance = sum((x - avg) ** 2 for x in curr_period_scores) / len(curr_period_scores)
            
            if variance > 1.8:
                overall_trend = "Your emotions have been quite fluctuating lately. 🌊"
                recommendations = ["Practice deep breathing", "Identify sudden triggers", "Ensure regular sleep"]
            elif avg < 5.5: # More sensitive threshold
                overall_trend = "It seems like you've been going through a difficult stretch. 🌧️"
                recommendations = ["Be extra kind to yourself today", "Focus on small, manageable tasks", "Consider sharing your feelings with someone"]
            elif avg > 7.5:
                overall_trend = "You've been in a very positive space recently! ☀️"
                recommendations = ["Keep doing what makes you happy", "Record these positive moments", "Help someone else today"]
            else:
                overall_trend = "Your emotional state appears relatively stable. 😌"
                recommendations = ["Maintain your healthy routine", "Take time for self-reflection", "Keep up the consistent logging"]

    # [6] Streak
    activity_set = {d.date.strftime("%Y-%m-%d") for d in diaries} | {s.session_date.strftime("%Y-%m-%d") for s in sessions if s.session_date}
    streak = 0
    check_date = today_utc
    if today_utc.strftime("%Y-%m-%d") not in activity_set:
        check_date -= timedelta(days=1)
    while check_date.strftime("%Y-%m-%d") in activity_set:
        streak += 1
        check_date -= timedelta(days=1)

    return MoodSummaryResponse(
        status="success",
        entries=entries,
        total_days=days,
        overall_trend=overall_trend,
        recommendations=recommendations,
        triggers=triggers,
        current_streak=streak,
        weather_correlation=weather_correlation,
        previous_period_stats=prev_stats,
        word_cloud=word_cloud
    )

class StreakResponse(BaseModel):
    streak: int

@router.get("/mood/streak", response_model=StreakResponse)
def get_user_streak(
    db: Session = Depends(get_db),
    firebase_uid: str = Depends(get_current_user_uid)
):
    """
    High-speed endpoint to calculate user gamification streak without invoking AI.
    """
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    today_utc = datetime.utcnow().date()
    start_dt = datetime.combine(today_utc - timedelta(days=90), datetime.min.time())
    end_dt = datetime.combine(today_utc + timedelta(days=1), datetime.max.time())

    diaries = db.query(models.Diary).filter(
        models.Diary.user_id == user.id,
        models.Diary.date >= start_dt,
        models.Diary.date <= end_dt
    ).all()

    sessions = db.query(models.ChatSession).filter(
        models.ChatSession.user_id == user.id,
        models.ChatSession.session_date >= start_dt,
        models.ChatSession.session_date <= end_dt
    ).all()

    activity_set = set()
    for d in diaries:
        activity_set.add(d.date.strftime("%Y-%m-%d"))
    for s in sessions:
        if s.session_date:
            activity_set.add(s.session_date.strftime("%Y-%m-%d"))

    streak = 0
    today_key = today_utc.strftime("%Y-%m-%d")
    yesterday_key = (today_utc - timedelta(days=1)).strftime("%Y-%m-%d")

    current_date = today_utc
    if today_key not in activity_set and yesterday_key not in activity_set:
        return StreakResponse(streak=0)
    
    if today_key not in activity_set:
        current_date = today_utc - timedelta(days=1)
        
    while True:
        cur_key = current_date.strftime("%Y-%m-%d")
        if cur_key in activity_set:
            streak += 1
            current_date -= timedelta(days=1)
        else:
            break

    return StreakResponse(streak=streak)

