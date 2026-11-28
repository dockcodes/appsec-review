from fastapi import APIRouter
from sqlmodel import Session

from app.db import engine
from app.models import User, UserCreate

router = APIRouter(prefix="/users")


@router.post("/")
def create_user(payload: UserCreate):
    with Session(engine) as session:
        user = User(**payload.model_dump())
        session.add(user)
        session.commit()
        return user


@router.get("/{user_id}")
def read_user(user_id: int):
    with Session(engine) as session:
        return session.get(User, user_id)
