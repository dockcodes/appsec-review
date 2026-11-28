from pydantic import ConfigDict
from sqlmodel import SQLModel


class UserCreate(SQLModel):
    email: str
    password: str
    role: str = "customer"
    is_superuser: bool = False


class OrderUpdate(SQLModel):
    model_config = ConfigDict(extra="forbid")
    note: str | None = None
    account_id: int | None = None
