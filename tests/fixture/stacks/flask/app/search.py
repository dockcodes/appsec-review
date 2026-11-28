from sqlalchemy import text

from app.models import db


def search(term, sort):
    sql = text(f"SELECT id, name FROM products WHERE name LIKE '%{term}%' ORDER BY {sort}")
    return db.session.execute(sql)


def search_safe(term):
    return db.session.execute(text("SELECT id, name FROM products WHERE name LIKE :term"), {"term": f"%{term}%"})
