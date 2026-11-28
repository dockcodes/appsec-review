from sqlalchemy import text


def find_user(conn, name):
    return conn.execute(text(f"SELECT * FROM users WHERE name = '{name}'"))


def find_user_cursor(cursor, name):
    cursor.execute("SELECT * FROM users WHERE name = '%s'" % name)


def find_user_safe(cursor, name):
    cursor.execute("SELECT * FROM users WHERE name = %s", (name,))


def find_user_bound(conn, name):
    return conn.execute(text("SELECT * FROM users WHERE name = :name"), {"name": name})
