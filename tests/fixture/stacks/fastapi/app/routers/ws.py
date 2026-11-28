from fastapi import APIRouter, WebSocket

router = APIRouter()


@router.websocket("/ws/{room}")
async def room(websocket: WebSocket, room: str):
    await websocket.accept()
    async for message in websocket.iter_text():
        await websocket.send_text(message)
