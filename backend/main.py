from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime
import os
import logging
from dotenv import load_dotenv

# Ensure logs directory
os.makedirs("logs", exist_ok=True)
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s",
    handlers=[
        logging.FileHandler("logs/app.log", encoding="utf-8"),
        logging.StreamHandler()
    ]
)

load_dotenv()

# Database imports and initialization
from database import engine
from sqlalchemy import text
import models

def init_app_db():
    try:
        with engine.connect() as conn:
            conn.execute(text("CREATE EXTENSION IF NOT EXISTS vector;"))
            conn.commit()
            logging.info("✅ pgvector extension ensured.")
    except Exception as e:
        logging.error(f"❌ Failed to create pgvector extension: {e}")
        # Continue anyway, let it fail at create_all if it's a real issue
    
    models.Base.metadata.create_all(bind=engine)
    logging.info("✅ Database tables created.")

init_app_db()

# Include routers
from routers import users, diary, chat, mood, assessments
from fastapi import Request
import time

app = FastAPI(title="心理健康助手 API", version="2.0")

@app.middleware("http")
async def log_requests(request: Request, call_next):
    start_time = time.time()
    response = await call_next(request)
    process_time = (time.time() - start_time) * 1000
    logging.info(f"==> Request: {request.method} {request.url.path} - Status: {response.status_code} - Time: {process_time:.2f}ms")
    return response

# CORS setup - allowing all for debugging connectivity
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

os.makedirs("uploads/avatars", exist_ok=True)
from fastapi.staticfiles import StaticFiles
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

app.include_router(users.router, tags=["users"])
app.include_router(diary.router, tags=["diary"])
app.include_router(chat.router, tags=["chat"])
app.include_router(mood.router, tags=["mood"])
app.include_router(assessments.router, prefix="/assessments", tags=["assessments"])


@app.get("/")
def read_root():
    return {"message": "Welcome to MindCare API", "status": "active", "version": "2.1"}

@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "timestamp": datetime.now().isoformat(),
        "server": "MindCare-PostgreSQL-Backend",
        "debug": "You are connected to the correct Docker container!"
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)