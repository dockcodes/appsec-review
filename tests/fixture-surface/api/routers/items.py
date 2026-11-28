from fastapi import APIRouter, Depends

from ..deps import get_current_user, require_admin

router = APIRouter(
    prefix="/items",
    tags=["items"],
)


@router.get("/{item_id}")
async def read_item(item_id: int, user=Depends(get_current_user)):
    return {"id": item_id}


@router.post("/", dependencies=[Depends(require_admin)])
async def create_item(payload: dict):
    return payload


@router.delete("/{item_id}")
async def delete_item(
    item_id: int,
    user=Depends(get_current_user),
):
    return None


@router.websocket("/ws")
async def item_feed(websocket):
    await websocket.accept()
