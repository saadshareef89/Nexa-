"""
NEXA v5.0 Persistent AM/PM Cron Reminder Scheduler (0% idle CPU, persists across PC reboots in SQLite!)
- Strictly distinguishes AM vs PM ("5 PM" -> 17:00, "5 AM" -> 05:00, "every day at 9:00 AM", "in 20 minutes")
- Silent in background (NO popup box for cron reminders) — wakes Nexa cleanly to announce when due!
"""
import datetime, re, sqlite3, threading, time
from pathlib import Path
from contextlib import closing, contextmanager
from typing import Callable, Dict, List, Optional, Tuple


def parse_reminder_time(time_str: str, now: Optional[datetime.datetime] = None) -> Tuple[Optional[datetime.datetime], str]:
    now = now or datetime.datetime.now()
    s = (time_str or "").strip().lower()

    m_rel = re.search(r"in\s+(\d+(?:\.\d+)?)\s*(sec|second|seconds|min|minute|minutes|hr|hour|hours)\b", s)
    if m_rel:
        val, unit = float(m_rel.group(1)), m_rel.group(2)
        delta = datetime.timedelta(seconds=val if unit.startswith("sec") else (val * 60 if unit.startswith("min") else val * 3600))
        return now + delta, "once"

    repeat = "daily" if any(k in s for k in ("every day", "daily", "everyday")) else "once"
    add_day = "tomorrow" in s

    # Strict explicit AM / PM
    m_ampm = re.search(r"\b(\d{1,2})(?::(\d{2}))?\s*(a\.?m\.?|p\.?m\.?)\b", s)
    if m_ampm:
        hr, mn = int(m_ampm.group(1)), int(m_ampm.group(2) or 0)
        is_pm = m_ampm.group(3).startswith("p")
        if hr == 12: hr = 12 if is_pm else 0
        elif is_pm: hr += 12
        dt = now.replace(hour=hr % 24, minute=mn % 60, second=0, microsecond=0)
        if add_day or dt <= now: dt += datetime.timedelta(days=1)
        return dt, repeat

    # 24-hour explicit HH:MM
    m_24 = re.search(r"\b(\d{1,2}):(\d{2})\b", s)
    if m_24:
        hr, mn = int(m_24.group(1)), int(m_24.group(2))
        dt = now.replace(hour=hr % 24, minute=mn % 60, second=0, microsecond=0)
        if add_day or dt <= now: dt += datetime.timedelta(days=1)
        return dt, repeat

    # Bare hour ("at 5") -> nearest upcoming AM or PM occurrence
    m_hr = re.search(r"\b(?:at\s+)?(\d{1,2})\b", s)
    if m_hr:
        h12 = int(m_hr.group(1))
        if 1 <= h12 <= 12:
            cands = []
            for h24 in (h12 % 12, (h12 % 12) + 12):
                d = now.replace(hour=h24, minute=0, second=0, microsecond=0)
                if d <= now: d += datetime.timedelta(days=1)
                cands.append(d)
            dt = min(cands)
            if add_day: dt = now.replace(hour=h12 % 12, minute=0, second=0, microsecond=0) + datetime.timedelta(days=1)
            return dt, repeat
    return None, repeat


class CronScheduler:
    def __init__(self, db_path: Path, on_due: Callable[[Dict], None]):
        self.db_path = Path(db_path)
        self.on_due = on_due
        self._running = True

    def start(self) -> None:
        threading.Thread(target=self._loop, daemon=True).start()

    def stop(self) -> None:
        self._running = False

    @contextmanager
    def _conn(self):
        with closing(sqlite3.connect(str(self.db_path), timeout=5.0)) as conn, conn:
            yield conn

    def add_reminder(self, time_str: str, message: str, repeat: str = "") -> str:
        dt, parsed_rep = parse_reminder_time(time_str)
        if dt is None:
            return f"Could not understand time '{time_str}'. Please specify e.g. '5:00 PM', '8:30 AM', 'every day at 9 AM', or 'in 20 minutes'."
        rep = (repeat or parsed_rep or "once").strip().lower()
        t_lbl = dt.strftime("%I:%M %p (%b %d)")
        with self._conn() as c:
            cur = c.execute(
                "INSERT INTO scheduled_jobs (kind, label, run_at, repeat, time_label, active) VALUES (?, ?, ?, ?, ?, 1)",
                ("reminder", message.strip(), dt.timestamp(), rep, t_lbl),
            )
            jid = cur.lastrowid
            c.commit()
        return f"SUCCESS: Reminder #{jid} scheduled for **{t_lbl}** ({rep}): \"{message.strip()}\"."

    def list_reminders(self) -> List[Dict]:
        with self._conn() as c:
            rows = c.execute("SELECT id, label, run_at, repeat, time_label FROM scheduled_jobs WHERE active = 1 ORDER BY run_at ASC").fetchall()
        return [{"id": r[0], "label": r[1], "run_at": r[2], "repeat": r[3], "time_label": r[4]} for r in rows]

    def delete_reminder(self, job_id: int) -> str:
        with self._conn() as c:
            c.execute("UPDATE scheduled_jobs SET active = 0 WHERE id = ?", (int(job_id),))
            c.commit()
        return f"Cancelled reminder #{job_id}."

    def _loop(self) -> None:
        while self._running:
            time.sleep(1.0)
            now = time.time()
            try:
                with self._conn() as c:
                    due = c.execute("SELECT id, label, run_at, repeat, time_label FROM scheduled_jobs WHERE active = 1 AND run_at <= ?", (now,)).fetchall()
                    for jid, lbl, run_at, rep, t_lbl in due:
                        if rep == "daily":
                            nxt = datetime.datetime.fromtimestamp(run_at) + datetime.timedelta(days=1)
                            while nxt.timestamp() <= now: nxt += datetime.timedelta(days=1)
                            c.execute("UPDATE scheduled_jobs SET run_at = ?, time_label = ? WHERE id = ?", (nxt.timestamp(), nxt.strftime("%I:%M %p (%b %d)"), jid))
                        else:
                            c.execute("UPDATE scheduled_jobs SET active = 0 WHERE id = ?", (jid,))
                        c.commit()
                        self.on_due({"id": jid, "label": lbl, "repeat": rep, "time_label": t_lbl})
            except Exception:
                continue

