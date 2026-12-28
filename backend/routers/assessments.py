from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List, Optional
from dependencies import get_db, get_current_user_uid
import crud, models, schemas

router = APIRouter()

@router.post("/who5", response_model=schemas.WHO5Assessment)
def submit_who5_assessment(
    assessment: schemas.WHO5AssessmentCreate,
    db: Session = Depends(get_db),
    firebase_uid: str = Depends(get_current_user_uid)
):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return crud.create_who5_assessment(db, assessment, user.id)

@router.get("/who5/latest", response_model=Optional[schemas.WHO5Assessment])
def get_latest_who5(
    db: Session = Depends(get_db),
    firebase_uid: str = Depends(get_current_user_uid)
):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return crud.get_latest_who5_assessment(db, user.id)

@router.get("/who5/history", response_model=List[schemas.WHO5Assessment])
def get_who5_history(
    limit: int = 10,
    db: Session = Depends(get_db),
    firebase_uid: str = Depends(get_current_user_uid)
):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return crud.get_user_who5_history(db, user.id, limit)
