import os
from dotenv import load_dotenv
import google.generativeai as genai
from sqlalchemy.orm import Session
from database import SessionLocal
from models import KnowledgeCard

load_dotenv()

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
genai.configure(api_key=GEMINI_API_KEY)

# ---------------------------------------------------------------------------
# Knowledge cards: 10 English cards covering core psychological scenarios.
# ---------------------------------------------------------------------------
INITIAL_CARDS = [

# --- Anxiety & Stress (1–6)

{
"category":"anxiety",
"scenario":"User feels anxious before exams or deadlines.",
"strategy":"Encourage slow breathing and breaking tasks into small, manageable steps.",
"source":"WHO stress management + CBT",
"evidence_level":"guideline"
},

{
"category":"anxiety",
"scenario":"User experiences general worry or nervousness.",
"strategy":"Validate feelings and guide grounding or breathing exercises.",
"source":"WHO stress guide",
"evidence_level":"guideline"
},

{
"category":"panic",
"scenario":"User experiences panic symptoms such as rapid heartbeat or dizziness.",
"strategy":"Use grounding techniques such as the 5-4-3-2-1 sensory method.",
"source":"WHO stress management",
"evidence_level":"guideline"
},

{
"category":"stress",
"scenario":"User feels overwhelmed by too many responsibilities.",
"strategy":"Encourage prioritizing tasks and focusing on one small action at a time.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"stress",
"scenario":"User reports work-related pressure or burnout signs.",
"strategy":"Encourage regular breaks and setting realistic expectations.",
"source":"WHO stress guide",
"evidence_level":"guideline"
},

{
"category":"anxiety",
"scenario":"User fears social situations or interactions.",
"strategy":"Encourage gradual exposure and self-compassion.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

# --- Depression & Mood (7–12)

{
"category":"depression",
"scenario":"User feels sad or emotionally low.",
"strategy":"Encourage small meaningful activities to rebuild engagement.",
"source":"NICE + CBT",
"evidence_level":"evidence-informed"
},

{
"category":"depression",
"scenario":"User lacks motivation or energy.",
"strategy":"Suggest starting with very small, achievable tasks.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"depression",
"scenario":"User expresses hopelessness about the future.",
"strategy":"Validate feelings and highlight small signs of progress.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"depression",
"scenario":"User feels emotionally numb or disconnected.",
"strategy":"Encourage gentle engagement with surroundings or activities.",
"source":"ACT",
"evidence_level":"evidence-informed"
},

{
"category":"depression",
"scenario":"User reports constant fatigue or exhaustion.",
"strategy":"Encourage rest and gradual reintroduction of activities.",
"source":"WHO",
"evidence_level":"guideline"
},

{
"category":"depression",
"scenario":"User blames themselves excessively.",
"strategy":"Help reframe thoughts into a more balanced perspective.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

# --- Cognitive Patterns (13–18)

{
"category":"cognitive",
"scenario":"User overthinks and cannot stop thinking.",
"strategy":"Redirect attention to present-moment activities.",
"source":"ACT",
"evidence_level":"evidence-informed"
},

{
"category":"cognitive",
"scenario":"User expects the worst outcomes.",
"strategy":"Encourage evaluating evidence for and against these thoughts.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"cognitive",
"scenario":"User struggles with perfectionism.",
"strategy":"Encourage flexible standards and acceptance of mistakes.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"cognitive",
"scenario":"User is stuck in repetitive rumination.",
"strategy":"Encourage shifting attention to physical or external activities.",
"source":"ACT",
"evidence_level":"evidence-informed"
},

{
"category":"cognitive",
"scenario":"User focuses mainly on negative experiences.",
"strategy":"Encourage noticing balanced or neutral aspects of situations.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"anxiety",
"scenario":"User struggles with uncertainty and lack of control.",
"strategy":"Encourage acceptance of uncertainty and focus on controllable actions.",
"source":"ACT",
"evidence_level":"evidence-informed"
},

# --- Behavior & Lifestyle (19–24)

{
"category":"sleep",
"scenario":"User has difficulty falling asleep.",
"strategy":"Encourage resting without forcing sleep and reducing pressure.",
"source":"NICE sleep hygiene",
"evidence_level":"guideline"
},

{
"category":"behavior",
"scenario":"User procrastinates on important tasks.",
"strategy":"Encourage starting with a 5-minute action to reduce resistance.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"stress",
"scenario":"User feels burned out.",
"strategy":"Encourage rest, boundaries, and reducing workload.",
"source":"WHO",
"evidence_level":"guideline"
},

{
"category":"behavior",
"scenario":"User lacks daily structure or routine.",
"strategy":"Suggest creating simple and consistent daily routines.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"behavior",
"scenario":"User avoids situations due to fear.",
"strategy":"Encourage gradual exposure to feared situations.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"behavior",
"scenario":"User has very low energy levels.",
"strategy":"Encourage gentle activity and gradual increase in engagement.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

# --- Relationships & Self (25–30)

{
"category":"relationship",
"scenario":"User is in conflict with others.",
"strategy":"Encourage calm communication and understanding perspectives.",
"source":"CBT interpersonal skills",
"evidence_level":"evidence-informed"
},

{
"category":"emotion",
"scenario":"User feels lonely or isolated.",
"strategy":"Encourage small social connections or reaching out.",
"source":"WHO",
"evidence_level":"guideline"
},

{
"category":"emotion",
"scenario":"User feels rejected or excluded.",
"strategy":"Validate emotions and encourage balanced interpretation.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"self",
"scenario":"User has low self-esteem.",
"strategy":"Encourage a more balanced and realistic self-view.",
"source":"CBT",
"evidence_level":"evidence-informed"
},

{
"category":"self",
"scenario":"User compares themselves to others frequently.",
"strategy":"Encourage focusing on personal growth and progress.",
"source":"ACT",
"evidence_level":"evidence-informed"
},

{
"category":"self",
"scenario":"User feels lost or lacks direction in life.",
"strategy":"Encourage exploring personal values and meaningful goals.",
"source":"ACT",
"evidence_level":"evidence-informed"
}

]


def get_embedding(text: str) -> list:
    """Get embedding using the correct task_type for document storage."""
    result = genai.embed_content(
        model="models/gemini-embedding-001",
        content=text,
        # Fix: use retrieval_document for knowledge base cards.
        # Must be paired with retrieval_query at retrieval time.
        task_type="retrieval_document"
    )
    return result['embedding']


def init_knowledge():
    from database import engine
    from sqlalchemy import text
    import models

    db: Session = SessionLocal()

    print("Ensuring database schema...")
    with engine.connect() as conn:
        conn.execute(text("CREATE EXTENSION IF NOT EXISTS vector;"))
        conn.commit()
    models.Base.metadata.create_all(bind=engine)

    # Dynamically verify embedding dimension
    print("Testing Gemini embedding dimension...")
    test_emb = get_embedding("Hello")
    dim = len(test_emb)
    print(f"Gemini Embedding Dimension: {dim}")

    existing_count = db.query(KnowledgeCard).count()
    if existing_count == len(INITIAL_CARDS):
        print(f"Skipping: {existing_count} cards already exist (target: {len(INITIAL_CARDS)}).")
        db.close()
        return

    # Wipe stale cards so we can re-seed cleanly if the count is wrong
    if existing_count > 0:
        print(f"Clearing {existing_count} old cards before re-seeding...")
        db.query(KnowledgeCard).delete()
        db.commit()

    print(f"Seeding {len(INITIAL_CARDS)} knowledge cards...")
    for i, card in enumerate(INITIAL_CARDS):
        emb = get_embedding(card["scenario"])
        db_card = KnowledgeCard(
            category=card["category"],
            scenario=card["scenario"],
            strategy=card["strategy"],
            source=card["source"],
            evidence_level=card["evidence_level"],
            embedding=emb
        )
        db.add(db_card)
        print(f"  [{i+1}/{len(INITIAL_CARDS)}] {card['category']}")

    db.commit()
    print(f"Knowledge base seeded with {len(INITIAL_CARDS)} cards.")

    # Create HNSW index AFTER data is inserted (dimension is now known).
    # Requires the column to be typed Vector(dim), not untyped Vector.
    # If the column was created without a dimension (legacy), this step is
    # skipped gracefully — retrieval still works via sequential scan.
    print("Attempting to create HNSW vector index...")
    try:
        with engine.connect() as conn:
            conn.execute(text(
                "CREATE INDEX IF NOT EXISTS knowledge_cards_embedding_hnsw_idx "
                "ON knowledge_cards USING hnsw (embedding vector_cosine_ops) "
                "WITH (m = 16, ef_construction = 64);"
            ))
            conn.commit()
        print("HNSW index created.")
    except Exception as idx_err:
        print(f"HNSW index skipped (column may lack fixed dimensions): {idx_err}")
        print("Tip: update 'embedding = Column(Vector)' to 'Column(Vector(3072))' in models.py,")
        print("     then drop and recreate the table to enable the index.")

    db.close()
    print("Knowledge base initialised successfully.")


if __name__ == "__main__":
    init_knowledge()
