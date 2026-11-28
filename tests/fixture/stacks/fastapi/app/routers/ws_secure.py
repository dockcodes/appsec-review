from fastapi import APIRouter, Depends, WebSocket

from app.auth import get_ws_user
from app.models import User

router = APIRouter()


@router.websocket("/ws/secure/{room}")
async def secure_room(websocket: WebSocket, room: str, user: User = Depends(get_ws_user)):
    await websocket.accept()
