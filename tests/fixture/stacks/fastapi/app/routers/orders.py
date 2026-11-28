from fastapi import APIRouter, BackgroundTasks, Depends
from sqlmodel import Session, select

from app.auth import get_current_user
from app.db import get_session
from app.models import Order, OrderPublic, OrderUpdate, User
from app.tasks import send_receipt

router = APIRouter(prefix="/orders", dependencies=[Depends(get_current_user)])


@router.get("/{order_id}", response_model=OrderPublic)
def read_order(order_id: int, user: User = Depends(get_current_user), session: Session = Depends(get_session)):
    return session.exec(select(Order).where(Order.id == order_id, Order.owner_id == user.id)).one()


@router.patch("/{order_id}")
def update_order(order_id: int, payload: OrderUpdate, background_tasks: BackgroundTasks, user: User = Depends(get_current_user)) -> OrderPublic:
    background_tasks.add_task(send_receipt, payload.account_id)
    background_tasks.add_task(send_receipt, order_id, user.id)
    return OrderPublic(id=order_id)
