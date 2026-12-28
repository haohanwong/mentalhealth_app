from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from datetime import datetime
import schemas, crud, models
from dependencies import get_db, get_current_user_uid
from utils import check_sensitive
from langdetect import detect
import google.generativeai as genai
import os
import logging
from database import SessionLocal

# Reuse the already-loaded EmotionAnalyzer singleton from diary router (avoids reloading 250MB weights)
from routers.diary import emotion_analyzer as _emotion_analyzer, EMOTION_EMOJI_MAP

router = APIRouter()

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
genai.configure(api_key=GEMINI_API_KEY)

from fastapi.responses import StreamingResponse
import json
import asyncio

async def evaluate_chat_risk(message: str) -> str:
    """
    Use Gemini 1.5 Flash to quickly evaluate the risk level of a user message.
    Returns: 'CRISIS', 'CONCERN', or 'SAFE'
    """
    prompt = f"""
    You are a professional psychiatric triage expert. Analyze the user's message and categorize it into EXACTLY one of these labels:
    
    1. 'CRISIS': Mentions suicide, self-harm, specific plans to die, or immediate danger.
    2. 'CONCERN': Expresses deep sadness, hopelessness, severe depression, but NO mention of suicide or self-harm.
    3. 'SAFE': General conversation, daily stress, or normal emotional sharing.

    User Message: "{message}"
    Label (Output ONLY the word):"""
    
    try:
        model = genai.GenerativeModel('gemini-2.5-flash')
        response = await model.generate_content_async(
            prompt, 
            generation_config=genai.types.GenerationConfig(temperature=0)
        )
        result = response.text.strip().upper()
        # Clean up potential extra text
        if 'CRISIS' in result: return 'CRISIS'
        if 'CONCERN' in result: return 'CONCERN'
        return 'SAFE'
    except Exception as e:
        logging.error(f"Risk Evaluation Error: {e}")
        return 'SAFE'

async def generate_and_save_summary(session_id: int):
    """
    Summarize a completed chat session using Gemini and persist the result.
    Called as a background task when a new session starts, to capture the previous one.
    """
    db = SessionLocal()
    try:
        messages = crud.get_session_messages(db, session_id=session_id)
        user_msgs = [m for m in messages if m.sender == "user" and not m.is_welcome and not m.is_error]
        if len(user_msgs) < 2:
            # Session too short to summarize meaningfully
            return

        # Build a compact conversation log (truncate long messages)
        convo_lines = []
        for m in messages:
            if m.is_welcome or m.is_error:
                continue
            role = "User" if m.sender == "user" else "AI"
            convo_lines.append(f"{role}: {m.text[:250]}")

        prompt = (
            "You are summarizing a mental health support conversation for future reference. "
            "Write a concise 2-4 sentence summary in third person covering: "
            "(1) the user's main emotional state or concern, "
            "(2) any specific life events or stressors mentioned, "
            "(3) any coping strategies that were discussed or seemed helpful. "
            "Be factual and compassionate. Do not add judgements.\n\n"
            f"Conversation:\n" + "\n".join(convo_lines[:40]) + "\n\nSummary:"
        )

        model = genai.GenerativeModel('gemini-2.5-flash')
        response = await model.generate_content_async(
            prompt,
            generation_config=genai.types.GenerationConfig(temperature=0.3, max_output_tokens=200)
        )
        summary = response.text.strip()
        crud.update_session_summary(db, session_id=session_id, summary=summary)
        logging.info(f"Session {session_id} summarized: {summary[:80]}...")
    except Exception as e:
        logging.error(f"Session summary generation failed for session {session_id}: {e}")
    finally:
        db.close()

@router.post("/chat/stream")
async def chat(req: schemas.ChatRequest, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """Chat with the AI, maintaining conversation memory and streaming the response with RAG enhancement."""
    user_message = req.user_message.strip()
    
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    try:
        lang = detect(user_message)
    except:
        lang = "en"

    # [1] Pre-processing: Fetch or Create Session
    if not req.session_id:
        now_utc = datetime.utcnow()
        session = crud.create_chat_session(db, user_id=user.id, session_date=now_utc)
        logging.info(f"Auto-created new session: {session.id}")
        # Summarize the most recent unsummarized session in the background
        prev = crud.get_latest_unsummarized_session(db, user_id=user.id, exclude_session_id=session.id)
        if prev:
            asyncio.create_task(generate_and_save_summary(prev.id))
            logging.info(f"Triggered background summary for previous session {prev.id}")
    else:
        session = db.query(models.ChatSession).filter(
            models.ChatSession.id == req.session_id, 
            models.ChatSession.user_id == user.id
        ).first()
    
    if not session:
        raise HTTPException(status_code=404, detail="Chat Session not found or unauthorized")

    # [2] Persistence: Save the incoming User Message
    user_msg_schema = schemas.ChatMessageCreate(sender="user", text=user_message, timestamp=datetime.utcnow())
    crud.add_chat_message(db, session_id=session.id, message=user_msg_schema)
    _trigger_session_emotion_update(db, session.id)

    # [4] Return StreamingResponse immediately to establish connection
    # Move heavy logic (Risk, RAG, SysInstr) inside the generator to avoid blocking the initial response.
    
    async def generate():
        db_gen = SessionLocal()
        full_reply = ""
        try:
            # Yield session ID immediately so frontend can sync
            yield "data: " + json.dumps({"type": "id", "session_id": session.id}) + "\n\n"
            await asyncio.sleep(0.01) # Yield to event loop

            # [A] Risk Assessment (Moved inside)
            is_keyword_sensitive = check_sensitive(user_message)
            risk_level = "SAFE"
            if is_keyword_sensitive:
                risk_level = "CRISIS"
            else:
                risk_level = await evaluate_chat_risk(user_message)
            
            # CRISIS Handling
            if risk_level == "CRISIS":
                reply_text = (
                    "我听到你现在可能很难受，我很关心你。\n\n如果你感到处于危险中，请务必联系专业人士。这里有一些求助资源：\n- **马来西亚心理危机热线 (Befrienders KL)**：03-4265 7995\n- **紧急求助电话**：999"
                    if lang == "zh-cn" else
                    "I hear that you might be going through a very difficult time.\n\nIf you are in immediate danger, please reach out to a professional. Here are some resources:\n- **Befrienders KL (Malaysia)**: +60 3-4265 7995\n- **Emergency Services**: 999"
                )
                yield "data: " + json.dumps({"type": "chunk", "status": "crisis", "content": reply_text}) + "\n\n"
                bot_msg_schema = schemas.ChatMessageCreate(sender="bot", text=reply_text, timestamp=datetime.utcnow(), is_error=True)
                crud.add_chat_message(db_gen, session_id=session.id, message=bot_msg_schema)
                yield "data: [DONE]\n\n"
                return

            # [B] Supportive footer for CONCERN
            supportive_footer = ""
            if risk_level == "CONCERN":
                supportive_footer = (
                    "\n\n---\n*💡 温馨提示：我感觉到你最近压力很大，如果你需要更专业的倾听，可以随时拨打马来西亚心理支持热线：03-4265 7995。*"
                    if lang == "zh-cn" else
                    "\n\n---\n*💡 Note: I can feel you are going through a tough time. If you need a professional ear, you can always reach out to Befrienders KL at +60 3-4265 7995.*"
                )

            # [C] RAG & History building (Moved inside)
            gemini_history = []
            db_messages = crud.get_session_messages(db_gen, session_id=session.id)
            prior_messages = db_messages[:-1] if db_messages else []
            last_role = None
            for msg in prior_messages:
                if msg.is_error or msg.is_welcome: continue
                role = "user" if msg.sender == "user" else "model"
                if role == last_role:
                    gemini_history[-1]["parts"][0] += f"\n\n{msg.text}"
                else:
                    gemini_history.append({"role": role, "parts": [msg.text]})
                    last_role = role

            # RAG Retrieval
            retrieved_context = ""
            try:
                emb_result = genai.embed_content(model="models/gemini-embedding-001", content=user_message, task_type="retrieval_query")
                user_vector = emb_result['embedding']
                cards_with_dist = db_gen.query(models.KnowledgeCard, models.KnowledgeCard.embedding.cosine_distance(user_vector).label("distance")).order_by("distance").limit(3).all()
                strategies = [f"- [{c.category}]: {c.strategy}" for c, d in cards_with_dist if d <= 0.45]
                if strategies:
                    retrieved_context = "\n\n[REFERENCE CONTEXT — use as inspiration only]:\n" + "\n".join(strategies)
            except Exception as e:
                logging.error(f"RAG Error: {e}")

            # Past Memory
            past_sessions = crud.get_recent_session_summaries(db_gen, user_id=user.id, exclude_session_id=session.id, limit=2)
            memory_block = ""
            if past_sessions:
                memory_block = "\n\n[PAST MEMORY]:\n" + "\n".join([f"- {s.summary}" for s in past_sessions])

            # [D] System Instruction
            if lang == "zh-cn":
                sys_instr = ("你是一个温暖、充满同理心的朋友。回复简短自然（2-3句）。始终用中文回复。不要提及任何心理学专有名词。" + memory_block + retrieved_context)
            else:
                sys_instr = ("You are a warm, empathetic peer supporter. Give brief (2-3 sentences) conversational responses. Always reply in English. NEVER mention psychological jargon." + memory_block + retrieved_context)

            if gemini_history and gemini_history[0]["role"] == "model":
                gemini_history.pop(0)

            # [E] Start Async Streaming
            model = genai.GenerativeModel('gemini-2.5-flash', system_instruction=sys_instr)
            chat_session = model.start_chat(history=gemini_history)
            
            response = await chat_session.send_message_async(user_message, stream=True)
            async for chunk in response:
                if chunk.text:
                    full_reply += chunk.text
                    logging.info(f"Streaming chunk for session {session.id}: {len(chunk.text)} chars")
                    yield "data: " + json.dumps({"type": "chunk", "status": "ok", "content": chunk.text, "risk": risk_level}) + "\n\n"
                    await asyncio.sleep(0.02) # Force event loop yield and network flush
            
            # Finalize
            final_content = full_reply + supportive_footer
            if supportive_footer:
                yield "data: " + json.dumps({"type": "chunk", "status": "ok", "content": supportive_footer, "risk": risk_level}) + "\n\n"

            if final_content.strip():
                bot_msg_schema = schemas.ChatMessageCreate(sender="bot", text=final_content, timestamp=datetime.utcnow())
                crud.add_chat_message(db_gen, session_id=session.id, message=bot_msg_schema)
                
            _trigger_session_emotion_update(db_gen, session.id)
            yield "data: [DONE]\n\n"
            
        except Exception as e:
            logging.error(f"Streaming Error: {e}")
            yield "data: " + json.dumps({"type": "error", "content": f"⚠️ Request Error: {str(e)}"}) + "\n\n"
        finally:
            db_gen.close()
            
    return StreamingResponse(
        generate(), 
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no"
        }
    )


@router.post("/chat/sessions", response_model=schemas.ChatSession)
def create_new_session(db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    # Create an empty session initialized right now
    now_utc = datetime.utcnow()
    # Provide a meaningful default for sorting and logic fallback
    session = crud.create_chat_session(db, user_id=user.id, session_date=now_utc)
    return session

@router.post("/chat/save", response_model=schemas.ChatMessage)
def save_chat_message(message: schemas.ChatMessageCreate, session_id: int, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    session = db.query(models.ChatSession).filter(
        models.ChatSession.id == session_id,
        models.ChatSession.user_id == user.id
    ).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    
    saved_msg = crud.add_chat_message(db, session_id=session.id, message=message)

    # After saving a user message (not bot), re-analyze session emotion and persist it
    if message.sender == "user" and not message.is_welcome and not message.is_error:
        _trigger_session_emotion_update(db, session.id)

    return saved_msg

def _trigger_session_emotion_update(db: Session, session_id: int):
    """Internal helper to analyze entire session text and update the session's overall emotion icon."""
    try:
        # Collect all user messages in this session for aggregated analysis
        all_msgs = crud.get_session_messages(db, session_id=session_id)
        user_texts = [m.text for m in all_msgs if m.sender == "user" and not m.is_welcome and not m.is_error]
        
        if user_texts:
            combined_text = " ".join(user_texts)
            result = _emotion_analyzer.analyze(combined_text)
            dominant = result.get("dominant_emotion", "unknown")
            emoji = EMOTION_EMOJI_MAP.get(dominant, "📝")
            crud.update_session_emotion(db, session_id=session_id, emotion=dominant, emoji=emoji)
            logging.info(f"Session {session_id} emotion updated: {dominant} {emoji}")
    except Exception as e:
        logging.warning(f"Session emotion update failed (non-fatal): {e}")


@router.get("/chat/sessions", response_model=List[schemas.ChatSession])
def get_user_sessions(db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return crud.get_user_chat_sessions(db, user_id=user.id)

@router.delete("/chat/sessions/{session_id}")
def delete_user_session(session_id: int, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    success = crud.delete_chat_session(db, session_id=session_id, user_id=user.id)
    if not success:
        raise HTTPException(status_code=404, detail="Session not found or unauthorized")
    return {"status": "success", "message": "Session deleted"}

@router.get("/chat/messages/{session_id}", response_model=List[schemas.ChatMessage])
def get_messages_by_session(session_id: int, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id, models.ChatSession.user_id == user.id).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    return crud.get_session_messages(db, session_id=session_id)

@router.get("/chat/history", response_model=List[schemas.ChatMessage])
def get_chat_history(session_id: int, offset: int = 0, limit: int = 30, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
        
    session = db.query(models.ChatSession).filter(
        models.ChatSession.id == session_id, 
        models.ChatSession.user_id == user.id
    ).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    
    # Return the LATEST `limit` messages after applying offset, in chronological order.
    # DESC to get most recent, then reverse for display.
    messages = (
        db.query(models.ChatMessage)
        .filter(models.ChatMessage.session_id == session.id)
        .order_by(models.ChatMessage.timestamp.desc())
        .offset(offset)
        .limit(limit)
        .all()
    )
    messages.reverse()
    return messages

