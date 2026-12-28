from sqlalchemy import text
from database import engine

def migrate():
    # We do them one by one in separate transactions
    columns = [
        ("session_emotion", "VARCHAR"),
        ("session_emoji", "VARCHAR"),
        ("last_message_preview", "VARCHAR")
    ]
    
    for col_name, col_type in columns:
        with engine.connect() as conn:
            print(f"Checking {col_name}...")
            try:
                conn.execute(text(f"ALTER TABLE chat_sessions ADD COLUMN {col_name} {col_type};"))
                conn.commit()
                print(f"  Successfully added {col_name}.")
            except Exception as e:
                # If it already exists, just continue
                if "already exists" in str(e):
                    print(f"  {col_name} already exists.")
                else:
                    print(f"  Error adding {col_name}: {e}")

    print("Migration finished.")

if __name__ == "__main__":
    migrate()
