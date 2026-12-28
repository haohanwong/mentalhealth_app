from database import engine, Base
from sqlalchemy import text
import models

def init_db():
    print("Initializing database...")

    # Enable pgvector extension (must be done before create_all)
    with engine.connect() as conn:
        conn.execute(text("CREATE EXTENSION IF NOT EXISTS vector;"))
        conn.commit()
        print("pgvector extension enabled.")

    Base.metadata.create_all(bind=engine)
    print("Database initialized successfully.")

if __name__ == "__main__":
    init_db()
