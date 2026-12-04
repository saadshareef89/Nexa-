"""Lightweight SQLite persistent episodic memory for Nexa."""
import sqlite3
import time
from pathlib import Path
from contextlib import closing, contextmanager
from typing import Dict, List


class MemoryStore:
    def __init__(self, db_path: Path):
        self.db_path = Path(db_path)
        self._init_db()

    @contextmanager
    def _connect(self):
        with closing(sqlite3.connect(str(self.db_path), timeout=5.0)) as conn, conn:
            yield conn

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS memories (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    category TEXT NOT NULL,
                    content TEXT NOT NULL,
                    created_at REAL NOT NULL
                )
                """
            )
            conn.commit()

    def save(self, category: str, content: str) -> str:
        cat = (category or "general").strip().lower()[:40]
        txt = (content or "").strip()
        if not txt:
            return "Nothing to save."
        with self._connect() as conn:
            if conn.execute("SELECT id FROM memories WHERE lower(content) = lower(?)", (txt,)).fetchone():
                return f"Already remembered: {txt}"
            conn.execute("INSERT INTO memories (category, content, created_at) VALUES (?, ?, ?)", (cat, txt, time.time()))
            conn.commit()
        return f"Saved memory [{cat}]: {txt}"

    def search(self, query: str = "", limit: int = 10) -> List[Dict]:
        q = (query or "").strip().lower()
        with self._connect() as conn:
            if not q:
                rows = conn.execute("SELECT id, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (limit,)).fetchall()
            else:
                words = [w for w in q.split() if len(w) > 1][:5]
                if not words:
                    rows = conn.execute("SELECT id, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (limit,)).fetchall()
                else:
                    cond = " OR ".join(["lower(content) LIKE ? OR lower(category) LIKE ?" for _ in words])
                    params = []
                    for w in words:
                        params.extend([f"%{w}%", f"%{w}%"])
                    params.append(limit)
                    rows = conn.execute(f"SELECT id, category, content, created_at FROM memories WHERE {cond} ORDER BY id DESC LIMIT ?", params).fetchall()
        return [{"id": r[0], "category": r[1], "content": r[2], "created_at": r[3]} for r in rows]

    def get_prompt_summary(self, limit: int = 8) -> str:
        items = self.search("", limit=limit)
        if not items:
            return ""
        return "Known user memories:\n" + "\n".join(f"- [{m['category']}] {m['content']}" for m in items)

