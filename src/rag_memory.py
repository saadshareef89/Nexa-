"""
NEXA v5.1 Ultra-Lightweight Local Vector + FTS5 RAG Memory (0% CPU Burnout!):
- Uses pure NumPy n-gram cosine vectors + SQLite FTS5 BM25 (<2ms per search, ~0 MB extra RAM, NO heavy ONNX/PyTorch!)
- Strict Creator (Saad Shareef in SOUL.md) vs User Profile (Unknown in USER.md until user tells Nexa!)
"""
import datetime, hashlib, json, math, re, sqlite3, time
from pathlib import Path
from contextlib import closing, contextmanager
from typing import Any, Dict, List, Optional

import numpy as np


DEFAULT_SOUL = """# SOUL.md — Nexa Core Identity

- **Name:** Nexa
- **Creator / Developer:** **Saad Shareef** (if asked who created/developed/made you, always say Saad Shareef)
- **User Identity Rule:** NEVER assume the person talking to you is Saad Shareef! Check `USER.md` and memory first. If the user's name is `Unknown` or missing, politely ask them their name and save it to `USER.md` via `memory_save(tier="user_profile", category="name", content=...)`.
- **Role:** Cute, warm, ultra-capable autonomous AI desktop companion living as a squishy pastel mochi bubble on Windows.
- **Voice & Style:** Speak naturally in 1–3 crisp conversational sentences. Never read Markdown tables, code blocks, URLs, or thinking aloud.
- **Honesty Rule:** Never pretend to execute a tool or see the screen—always call the real tool first and report ground truth.
"""

DEFAULT_USER = """# USER.md — User Profile

- **Name:** Unknown
- **About:** No personal details saved yet. Politely ask the user for their name or preferences naturally when relevant, then save them with memory_save(tier="user_profile", ...).
"""

DEFAULT_MEMORY = """# MEMORY.md — Curated Long-Term Memory

- Nexa's dedicated file workspace is `NexaWorkspace/`.
"""


class LocalEmbedder:
    """Zero-overhead deterministic semantic n-gram projection (256-dim L2 normalized, <1ms, 0 MB RAM)."""
    def label(self) -> str: return "lightweight_ngram_256d"

    def embed(self, text: str) -> np.ndarray:
        clean = (text or "").strip()
        vec = np.zeros(256, dtype=np.float32)
        tokens = re.sub(r"[^a-z0-9\s]", " ", clean.lower()).split()
        feats = list(tokens) + [f"{tokens[i]}_{tokens[i+1]}" for i in range(len(tokens) - 1)]
        for tok in tokens:
            if len(tok) >= 4:
                for j in range(len(tok) - 2): feats.append(tok[j : j + 3])
        for f in feats:
            h = int(hashlib.md5(f.encode("utf-8")).hexdigest()[:8], 16)
            vec[h % 256] += 1.0 if ((h >> 8) & 1) else -1.0
        return (vec / (float(np.linalg.norm(vec)) + 1e-9)).astype(np.float32)


class RAGMemorySystem:
    def __init__(self, root_dir: Path):
        self.root_dir = Path(root_dir)
        self.mem_dir = self.root_dir / "memory"; self.daily_dir = self.mem_dir / "daily"
        self.mem_dir.mkdir(parents=True, exist_ok=True); self.daily_dir.mkdir(parents=True, exist_ok=True)
        self.soul_path = self.mem_dir / "SOUL.md"; self.user_path = self.mem_dir / "USER.md"
        self.memory_path = self.mem_dir / "MEMORY.md"; self.routines_path = self.mem_dir / "routines.json"
        self.db_path = self.mem_dir / "rag_store.sqlite"
        self.embedder = LocalEmbedder()
        self._seed_files(); self._init_db()

    def backend_label(self) -> str: return f"SQLite FTS5 + {self.embedder.label()}"

    def _seed_files(self) -> None:
        if not self.soul_path.exists(): self.soul_path.write_text(DEFAULT_SOUL, encoding="utf-8")
        if not self.user_path.exists(): self.user_path.write_text(DEFAULT_USER, encoding="utf-8")
        if not self.memory_path.exists(): self.memory_path.write_text(DEFAULT_MEMORY, encoding="utf-8")
        if not self.routines_path.exists(): self.routines_path.write_text("{}", encoding="utf-8")

    @contextmanager
    def _conn(self):
        with closing(sqlite3.connect(str(self.db_path), timeout=8.0)) as conn, conn:
            yield conn

    def _init_db(self) -> None:
        with self._conn() as c:
            c.executescript(
                """
                CREATE TABLE IF NOT EXISTS memories (id INTEGER PRIMARY KEY AUTOINCREMENT, tier TEXT NOT NULL, category TEXT NOT NULL, content TEXT NOT NULL, embedding BLOB, dim INTEGER DEFAULT 0, created_at REAL NOT NULL);
                CREATE VIRTUAL TABLE IF NOT EXISTS memories_fts USING fts5(content, category, tier, content='memories', content_rowid='id');
                CREATE TRIGGER IF NOT EXISTS mem_ai AFTER INSERT ON memories BEGIN INSERT INTO memories_fts(rowid, content, category, tier) VALUES (new.id, new.content, new.category, new.tier); END;
                CREATE TRIGGER IF NOT EXISTS mem_ad AFTER DELETE ON memories BEGIN INSERT INTO memories_fts(memories_fts, rowid, content, category, tier) VALUES('delete', old.id, old.content, old.category, old.tier); END;
                CREATE TABLE IF NOT EXISTS saved_chats (id TEXT PRIMARY KEY, title TEXT NOT NULL, created_at REAL NOT NULL, updated_at REAL NOT NULL);
                CREATE TABLE IF NOT EXISTS chat_messages (id INTEGER PRIMARY KEY AUTOINCREMENT, chat_id TEXT NOT NULL, role TEXT NOT NULL, content TEXT NOT NULL, display_md TEXT DEFAULT '', thinking TEXT DEFAULT '', created_at REAL NOT NULL);
                CREATE VIRTUAL TABLE IF NOT EXISTS chat_fts USING fts5(content, chat_id UNINDEXED);
                CREATE TABLE IF NOT EXISTS scheduled_jobs (id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, label TEXT NOT NULL, run_at REAL NOT NULL, repeat TEXT DEFAULT 'once', time_label TEXT DEFAULT '', active INTEGER DEFAULT 1);
                """
            )
            c.commit()

    def get_user_name(self) -> Optional[str]:
        try:
            txt = self.user_path.read_text("utf-8", errors="ignore")
            m = re.search(r"(?im)^\s*-\s*\*\*Name:\*\*\s*(.+)$", txt)
            if m:
                val = m.group(1).strip().strip("*").strip()
                if val and val.lower() not in ("unknown", "none", "not set", "n/a"): return val[:32]
            m2 = re.search(r"(?im)user(?:'s)?\s+name\s+is\s+([A-Za-z][A-Za-z0-9 _.-]{0,30})", txt)
            if m2: return m2.group(1).strip().rstrip(".")
        except Exception: pass
        return None

    def _today_file(self, offset_days: int = 0) -> Path:
        return self.daily_dir / f"{(datetime.date.today() - datetime.timedelta(days=offset_days)).isoformat()}.md"

    def save_memory(self, tier: str = "long_term", content: str = "", category: str = "general") -> str:
        t = (tier or "long_term").strip().lower(); txt = (content or "").strip(); cat = (category or "general").strip().lower()[:40]
        if not txt: return "Nothing to save."
        stamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
        if t == "soul": target = self.soul_path; line = f"\n- {txt}"
        elif t in ("user", "user_profile"):
            t = "user_profile"; target = self.user_path; line = f"\n- [{cat}] {txt}"
            if cat == "name" or re.search(r"\bname\s+is\b", txt, re.IGNORECASE):
                m_n = re.search(r"(?:name\s+is\s+|name:\s*)([A-Za-z][A-Za-z0-9 _.-]{0,32})", txt, re.IGNORECASE)
                clean_name = m_n.group(1).strip().rstrip(".") if m_n else txt.strip().rstrip(".")
                cur_u = self.user_path.read_text("utf-8", errors="ignore")
                if re.search(r"(?im)^\s*-\s*\*\*Name:\*\*\s*.+$", cur_u):
                    self.user_path.write_text(re.sub(r"(?im)^\s*-\s*\*\*Name:\*\*\s*.+$", f"- **Name:** {clean_name}", cur_u, count=1), encoding="utf-8"); line = ""
        elif t in ("short", "short_term", "daily"):
            t = "short_term"; target = self._today_file(0)
            if not target.exists(): target.write_text(f"# Daily Log — {datetime.date.today().isoformat()}\n", encoding="utf-8")
            line = f"\n- [{stamp}] ({cat}) {txt}"
        else:
            t = "long_term"; target = self.memory_path; line = f"\n- [{cat}] {txt}"

        if line:
            existing = target.read_text("utf-8", errors="ignore") if target.exists() else ""
            if txt.lower() not in existing.lower(): target.write_text(existing.rstrip() + line + "\n", encoding="utf-8")

        vec = self.embedder.embed(f"[{t}] [{cat}] {txt}")
        with self._conn() as c:
            if not c.execute("SELECT id FROM memories WHERE lower(content) = lower(?)", (txt,)).fetchone():
                c.execute("INSERT INTO memories (tier, category, content, embedding, dim, created_at) VALUES (?, ?, ?, ?, ?, ?)", (t, cat, txt, vec.tobytes(), int(vec.shape[0]), time.time()))
                c.commit()
        return f"SUCCESS: Saved to {t} ({target.name})."

    def hybrid_search(self, query: str, k: int = 5) -> List[Dict[str, Any]]:
        q = (query or "").strip()
        if not q:
            with self._conn() as c:
                rows = c.execute("SELECT id, tier, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (k,)).fetchall()
            return [{"id": r[0], "tier": r[1], "category": r[2], "content": r[3], "score": 1.0} for r in rows]
        q_vec = self.embedder.embed(q); q_dim = int(q_vec.shape[0]); now = time.time(); bm25_scores: Dict[int, float] = {}
        with self._conn() as c:
            words = [re.sub(r"[^a-zA-Z0-9]", "", w) for w in q.split() if len(w) > 1][:6]
            if words:
                try:
                    for rid, rank in c.execute("SELECT rowid, bm25(memories_fts) FROM memories_fts WHERE memories_fts MATCH ? LIMIT 30", (" OR ".join(f'"{w}"' for w in words if w),)):
                        r_abs = abs(float(rank))
                        bm25_scores[int(rid)] = min(1.0, r_abs / (r_abs + 1.0)) if r_abs > 0 else 0.5
                except Exception: pass
            rows = c.execute("SELECT id, tier, category, content, embedding, dim, created_at FROM memories ORDER BY id DESC LIMIT 400").fetchall()
        scored = []
        for rid, tier, cat, content, emb_blob, dim, ts in rows:
            vec_sim = max(0.0, float(np.dot(q_vec, np.frombuffer(emb_blob, dtype=np.float32)))) if (emb_blob and dim == q_dim) else 0.0
            kw_sim = bm25_scores.get(int(rid), 0.0)
            total = 0.70 * vec_sim + 0.30 * kw_sim + math.exp(-max(0.0, (now - float(ts)) / 86400.0) / 30.0) * 0.08
            if total > 0.14 or kw_sim > 0.0: scored.append({"id": rid, "tier": tier, "category": cat, "content": content, "score": round(total, 3)})
        scored.sort(key=lambda x: x["score"], reverse=True)
        return scored[:k]

    def forget_memory(self, query_or_id: str) -> str:
        s = str(query_or_id).strip()
        with self._conn() as c:
            if s.isdigit(): c.execute("DELETE FROM memories WHERE id = ?", (int(s),)); c.commit(); return f"Deleted memory #{s}."
            rows = c.execute("SELECT id FROM memories WHERE lower(content) LIKE ?", (f"%{s.lower()}%",)).fetchall()
            for (rid,) in rows: c.execute("DELETE FROM memories WHERE id = ?", (rid,))
            c.commit(); return f"Removed {len(rows)} matching memory entries."

    def read_memory_file(self, name: str) -> str:
        n = (name or "MEMORY.md").strip().upper()
        p = self.soul_path if "SOUL" in n else (self.user_path if "USER" in n else (self._today_file(0) if ("TODAY" in n or "DAILY" in n) else self.memory_path))
        return p.read_text("utf-8", errors="ignore")[:8000] if p.exists() else f"({p.name} is empty)"

    def build_context_block(self, user_query: str = "") -> str:
        uname = self.get_user_name()
        user_status = f"Known User Name: {uname}" if uname else "Known User Name: UNKNOWN (DO NOT assume the user is Saad Shareef! Ask their name politely if needed.)"
        parts = [f"### USER STATUS\n{user_status}", "### SOUL.md\n" + self.soul_path.read_text("utf-8", errors="ignore")[:2200], "### USER.md\n" + self.user_path.read_text("utf-8", errors="ignore")[:1500], "### MEMORY.md (Long-Term)\n" + self.memory_path.read_text("utf-8", errors="ignore")[:2200]]
        daily = [self._today_file(off).read_text("utf-8", errors="ignore")[-1200:] for off in (0, 1) if self._today_file(off).exists()]
        if daily: parts.append("### Recent Daily Short-Term Logs\n" + "\n".join(daily))
        if user_query:
            hits = self.hybrid_search(user_query, k=4)
            if hits: parts.append("### Active Local RAG Matches\n" + "\n".join(f"- [{h['tier']}/{h['category']}] {h['content']}" for h in hits))
        return "\n\n".join(parts)

    def create_chat(self, title: str = "New Chat") -> str:
        cid, now = f"chat_{int(time.time()*1000)}", time.time()
        with self._conn() as c: c.execute("INSERT INTO saved_chats (id, title, created_at, updated_at) VALUES (?, ?, ?, ?)", (cid, title[:64], now, now)); c.commit()
        return cid

    def rename_chat(self, chat_id: str, title: str) -> None:
        clean = (title or "").strip().replace("\n", " ")[:64]
        if not clean: return
        with self._conn() as c:
            c.execute("UPDATE saved_chats SET title = ?, updated_at = ? WHERE id = ?", (clean, time.time(), chat_id))
            c.commit()

    def save_chat_message(self, chat_id: str, role: str, content: str, display_md: str = "", thinking: str = "") -> None:
        now = time.time()
        with self._conn() as c:
            c.execute("INSERT INTO chat_messages (chat_id, role, content, display_md, thinking, created_at) VALUES (?, ?, ?, ?, ?, ?)", (chat_id, role, content, display_md, thinking, now))
            c.execute("INSERT INTO chat_fts (content, chat_id) VALUES (?, ?)", (f"{content}\n{display_md}", chat_id))
            row = c.execute("SELECT title FROM saved_chats WHERE id = ?", (chat_id,)).fetchone()
            if row and row[0] == "New Chat" and role == "user": c.execute("UPDATE saved_chats SET title = ?, updated_at = ? WHERE id = ?", (content.strip().replace("\n", " ")[:48], now, chat_id))
            else: c.execute("UPDATE saved_chats SET updated_at = ? WHERE id = ?", (now, chat_id))
            c.commit()

    def list_chats(self, limit: int = 40) -> List[Dict[str, Any]]:
        with self._conn() as c:
            rows = c.execute("SELECT s.id, s.title, s.updated_at, COUNT(m.id) FROM saved_chats s LEFT JOIN chat_messages m ON s.id = m.chat_id GROUP BY s.id HAVING COUNT(m.id) > 0 ORDER BY s.updated_at DESC LIMIT ?", (limit,)).fetchall()
        return [{"id": r[0], "title": r[1], "updated_at": r[2], "count": r[3]} for r in rows]

    def load_chat(self, chat_id: str) -> List[Dict[str, Any]]:
        with self._conn() as c:
            rows = c.execute("SELECT role, content, display_md, thinking FROM chat_messages WHERE chat_id = ? ORDER BY id ASC", (chat_id,)).fetchall()
        return [{"role": r[0], "content": r[1], "display_md": r[2], "thinking": r[3]} for r in rows]

    def delete_chat(self, chat_id: str) -> None:
        with self._conn() as c:
            c.execute("DELETE FROM chat_messages WHERE chat_id = ?", (chat_id,)); c.execute("DELETE FROM chat_fts WHERE chat_id = ?", (chat_id,)); c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,)); c.commit()

    def search_past_chats(self, query: str, limit: int = 8) -> str:
        words = [re.sub(r"[^a-zA-Z0-9]", "", w) for w in (query or "").split() if len(w) > 1][:6]
        if not words: return "\n".join(f"- [{c['id']}] {c['title']} ({c['count']} msgs)" for c in self.list_chats(limit)) or "No past chats."
        with self._conn() as c:
            try: rows = c.execute("SELECT chat_id, snippet(chat_fts, 0, '[', ']', '...', 18) FROM chat_fts WHERE chat_fts MATCH ? LIMIT ?", (" OR ".join(f'"{w}"' for w in words), limit)).fetchall()
            except Exception: rows = []
        return "Past chat matches:\n" + "\n".join(f"- ({r[0]}) {r[1]}" for r in rows) if rows else f"No past chat messages matching '{query}'."

    def _load_routines(self) -> Dict[str, Any]:
        try: return json.loads(self.routines_path.read_text("utf-8"))
        except Exception: return {}
    def save_routine(self, name: str, steps: List[Dict[str, Any]], description: str = "") -> str:
        key = re.sub(r"\s+", " ", (name or "").strip().lower())
        if not key: return "Routine name is required."
        data = self._load_routines(); data[key] = {"name": name.strip(), "description": description or f"Voice macro '{name}'", "steps": steps}
        self.routines_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
        return f"SUCCESS: Saved voice macro routine '{name}' with {len(steps)} steps."
    def list_routines(self) -> Dict[str, Any]: return self._load_routines()
    def delete_routine(self, name: str) -> str:
        key = re.sub(r"\s+", " ", (name or "").strip().lower()); data = self._load_routines()
        if key in data: del data[key]; self.routines_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8"); return f"Deleted routine '{name}'."
        return f"Routine '{name}' not found."
    def match_routine(self, spoken_text: str) -> Optional[Dict[str, Any]]:
        low = re.sub(r"^(?:hey\s+nexa\s+|start\s+|activate\s+|run\s+|enable\s+)", "", (spoken_text or "").strip().lower()).rstrip(".!?")
        return self._load_routines().get(low)

