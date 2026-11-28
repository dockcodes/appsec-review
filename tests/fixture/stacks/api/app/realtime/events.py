from flask_login import current_user
from flask_socketio import join_room

from app.extensions import socketio


@socketio.on("join")
def on_join(data):
    join_room(data["room"])


@socketio.on("join_own")
def on_join_own():
    join_room(f"user:{current_user.id}")
