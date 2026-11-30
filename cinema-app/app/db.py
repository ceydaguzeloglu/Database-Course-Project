"""MySQL connection handling for the Cinema Ticket System application.

Connection settings are read from environment variables, or from a `.env`
file next to this package's parent folder, so no password is hard-coded.
"""
import os
from contextlib import contextmanager
from pathlib import Path

import mysql.connector

APP_ROOT = Path(__file__).resolve().parent.parent


def _load_env_file():
    """Minimal .env reader: copies KEY=VALUE lines into os.environ."""
    env_path = APP_ROOT / ".env"
    if not env_path.exists():
        return
    for line in env_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip())


def get_connection():
    _load_env_file()
    return mysql.connector.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER", "root"),
        password=os.getenv("DB_PASSWORD", ""),
        database=os.getenv("DB_NAME", "CinemaTicketSystem"),
        charset="utf8mb4",
    )


@contextmanager
def transaction():
    """Yields a dictionary cursor; commits on success, rolls back on error."""
    conn = get_connection()
    cur = conn.cursor(dictionary=True)
    try:
        yield cur
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cur.close()
        conn.close()
