from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import orders, users

app = FastAPI(title="Orders API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
)
app.include_router(users.router)
app.include_router(orders.router)
