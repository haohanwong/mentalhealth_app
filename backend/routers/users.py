from fastapi import APIRouter, Depends, HTTPException, File, UploadFile
import uuid
import shutil
from sqlalchemy.orm import Session
import schemas, crud
from dependencies import get_db, get_current_user_uid

router = APIRouter()

@router.post("/users", response_model=schemas.User)
def sync_user(user: schemas.UserCreate, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """同步 Firebase 用户到 PostgreSQL"""
    if user.firebase_uid != firebase_uid:
        raise HTTPException(status_code=403, detail="UID mismatch")
    db_user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not db_user:
        return crud.create_user(db, user)
    return db_user

@router.delete("/users/me")
def delete_current_user(db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """删除当前用户及其所有数据"""
    success = crud.delete_user_entirely(db, firebase_uid)
    if not success:
        raise HTTPException(status_code=404, detail="User not found")
    return {"message": "User deleted successfully"}

@router.post("/users/me/avatar")
async def upload_avatar(
    file: UploadFile = File(...), 
    firebase_uid: str = Depends(get_current_user_uid)
):
    """Upload user avatar"""
    file_ext = file.filename.split('.')[-1]
    filename = f"{firebase_uid}_{uuid.uuid4().hex[:8]}.{file_ext}"
    filepath = f"uploads/avatars/{filename}"
    
    with open(filepath, "wb") as buffer:
        shutil.copyfileobj(file.file, buffer)
        
    url = f"/uploads/avatars/{filename}"
    return {"photoURL": url}
