"""
NEXA v5.1 Active Self-Improving Skills System (Lightweight & Auto-Loaded):
- Active Skill Auto-Injection guarantees Nexa ALWAYS reads & follows pc-control, memory-ops, and custom skills!
- Updated pc-control playbook uses Cloud Vision + 0..1000 Visual Ruler + Win32 UIA + High-Res crop_screen()
"""
import re, shutil, urllib.parse, urllib.request
from pathlib import Path
from typing import Callable, Dict, List, Optional

DANGEROUS_SKILL_PATTERNS = [r"invoke-expression.*http", r"iex\s*\(.*http", r"\bformat\s+[a-z]:", r"rm\s+-rf\s+/"]

PC_INTENT_RE = re.compile(
    r"\b(?:click|double[\s-]?click|right[\s-]?click|open|launch|close|minimize|maximize|snap|tile|"
    r"screen|desktop|taskbar|icon|folder|file|window|button|tab|menu|type|write|scroll|drag|select|press|shortcut|hotkey|video|browser|app)\b",
    re.IGNORECASE,
)

STARTER_SKILLS = {
    "pc-control": """---
name: pc-control
description: Lightweight Precision Windows PC control — Double-Click rules, Win32 UIA badges, 0..1000 visual ruler, and high-res crop_screen().
triggers: [click, double, open, screen, desktop, taskbar, icon, folder, window, button, app, type, scroll, drag, control, browser, video]
version: 2.1
---
# Precision Windows PC Control Playbook (MANDATORY!)

## 1. Exact Click Rules (NEVER confuse single-click vs double-click!)
- **DOUBLE-CLICK (`clicks=2`) is REQUIRED to open:**
  - Any **Desktop Icon** (`Desktop Icon "..."`).
  - Any **file or folder inside File Explorer** (`Explorer ListItem`, `Explorer DataItem`).
  - Never single-click a desktop icon or folder expecting it to open—single-click only selects it!
- **SINGLE-CLICK (`clicks=1`) is used for:**
  - Taskbar buttons (`Taskbar ...`), Start menu, browser tabs/links, buttons, input fields, and menu items.
- **INSTANT ALTERNATIVES:** Prefer `launch_app(...)`, `open_folder(...)`, and `open_url(...)` when opening known apps, folders, or websites.

## 2. Exact Grounding (ZERO Blind Pixel Spam!)
1. **ALWAYS call `see_screen(annotate_som=True)` FIRST.** It gives you numbered Win32 UIA `[mark_id]` badges (Window + Taskbar + Desktop Icons) AND a **0..1000 visual coordinate ruler** across the screen.
2. **PREFER `click_element(mark_id=..., clicks=1|2)` or `click_text(text_query="...", clicks=1|2)`** whenever a UIA badge matches your target.
3. **FOR UNLABELED / TINY TARGETS (web buttons, video icons, custom UI):**
   - Call `crop_screen(x1, y1, x2, y2, upscale=2)` FIRST to zoom in with a fine 0..1000 grid, read the exact center `(x, y)`, and click ONCE with `mouse_click(x, y, clicks=1|2)`.
   - **NEVER spam 3–4 blind clicks around approximate pixels!**
4. After critical clicks, verify with a quick `see_screen()` before proceeding.
""",
    "memory-ops": """---
name: memory-ops
description: Creator (Saad Shareef) vs User Profile separation, asking unknown user info, and local RAG memory writes.
triggers: [remember, memory, forget, name, who am i, creator, developer, profile, soul, preference]
version: 2.0
---
# Memory & User Identity Rules (MANDATORY!)

- **Creator / Developer:** **Saad Shareef** (`SOUL.md`). Only mention Saad Shareef when asked who created, built, or developed you.
- **Current User (`USER.md`):** If `Name: Unknown`, **NEVER assume the user is Saad Shareef!** Ask their name warmly when relevant, and save it immediately with `memory_save(tier="user_profile", category="name", content="User's name is <Name>")`.
""",
    "self-improving": """---
name: self-improving
description: Hermes-style self-improvement workflow — create or patch reusable skills after complex tasks or error recoveries.
triggers: [skill, skills, improve, learn, workflow, gotcha, install]
version: 1.0
---
# Self-Improving Skill Playbook

1. After solving a multi-step task (>=4 tool calls) or recovering from an error, call `skill_manage(action="patch" | "create", ...)` to save reusable procedures.
2. If the user gives ANY URL or local file to turn into a skill, call `install_skill_from_source(source=..., skill_name=...)`.
""",
    "web-research": """---
name: web-research
description: Free live online research combining multi-engine web_search with deep web_fetch reading.
triggers: [search, news, latest, price, weather, docs, research, fetch, online]
version: 1.0
---
# Web Research Skill

1. Call `web_search(query=..., max_results=6, news=...)` for live web or news results.
2. Call `web_fetch(url=...)` on the top 1–2 links for deep details.
3. Show structured tables/sources in `<display>` and speak a crisp 1–2 sentence takeaway in `<speak>`.
""",
}


def _slugify(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", (name or "custom-skill").lower()).strip("-")[:42] or "custom-skill"


def _parse_frontmatter(md_text: str) -> Dict[str, str]:
    m = re.match(r"^\s*---\s*\n(.*?)\n---", md_text or "", flags=re.DOTALL)
    meta: Dict[str, str] = {}
    if m:
        for ln in m.group(1).splitlines():
            if ":" in ln:
                k, v = ln.split(":", 1)
                meta[k.strip().lower()] = v.strip().strip('"').strip("'")
    return meta


def _parse_triggers(meta: Dict[str, str], slug: str) -> List[str]:
    raw = meta.get("triggers", "").strip().strip("[]")
    items = [t.strip().strip('"').strip("'").lower() for t in raw.split(",") if t.strip()]
    for w in slug.split("-"):
        if len(w) >= 3 and w not in items: items.append(w)
    return items


class SkillsManager:
    def __init__(self, root_dir: Path):
        self.root_dir = Path(root_dir)
        self.skills_dir = self.root_dir / "skills"
        self.skills_dir.mkdir(parents=True, exist_ok=True)
        self._seed_starters()

    def _seed_starters(self, force_core: bool = False) -> None:
        for slug, content in STARTER_SKILLS.items():
            f = self.skills_dir / slug / "SKILL.md"
            if force_core or not f.exists():
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_text(content.strip() + "\n", encoding="utf-8")

    def list_skills(self) -> List[Dict[str, str]]:
        out = []
        for p in sorted(self.skills_dir.glob("*/SKILL.md")):
            txt = p.read_text("utf-8", errors="ignore"); meta = _parse_frontmatter(txt)
            out.append({"name": meta.get("name") or p.parent.name, "slug": p.parent.name, "description": meta.get("description") or "Custom procedural skill.", "triggers": _parse_triggers(meta, p.parent.name), "path": str(p)})
        return out

    def get_skills_index(self, items=None) -> str:
        if items is None: items = self.list_skills()
        return "### Installed Skills Directory (call `load_skill(name)` for any other skill)\n" + "\n".join(f"- `{s['slug']}`: {s['description']}" for s in items) if items else ""

    def get_active_skills_block(self, user_query: str = "", max_skills: int = 3) -> str:
        items = self.list_skills()
        if not items: return ""
        q_low = (user_query or "").lower(); q_words = set(re.findall(r"[a-z0-9]{2,}", q_low)); is_pc = bool(PC_INTENT_RE.search(q_low))
        scored = []
        for s in items:
            slug, score = s["slug"], 0
            if slug == "pc-control" and is_pc: score += 10
            if slug == "memory-ops" and any(k in q_low for k in ("my name", "who am i", "remember", "forget", "creator", "who made", "who created", "memory", "profile")): score += 10
            if slug in q_low or s["name"].lower() in q_low: score += 8
            for trig in s.get("triggers", []):
                if trig and (trig in q_low if " " in trig else trig in q_words): score += 3
            desc_w = set(re.findall(r"[a-z0-9]{4,}", s["description"].lower())) - {"when", "with", "that", "this", "from", "skill", "using", "into"}
            if len(q_words & desc_w) >= 2: score += len(q_words & desc_w) * 2
            if score > 0: scored.append((score, s))
        scored.sort(key=lambda x: x[0], reverse=True)
        blocks = [f"#### ACTIVE SKILL: `{s['slug']}` (FOLLOW STRICTLY)\n{Path(s['path']).read_text('utf-8', errors='ignore').strip()[:3200]}" for _, s in scored[:max_skills]]
        idx = self.get_skills_index(items)
        return ("### AUTO-LOADED ACTIVE SKILLS FOR THIS TURN\n" + "\n\n".join(blocks) + "\n\n" + idx) if blocks else idx

    def load_skill(self, name: str) -> str:
        slug = _slugify(name); p = self.skills_dir / slug / "SKILL.md"
        if not p.exists():
            for s in self.list_skills():
                if name.lower() in s["slug"] or name.lower() in s["name"].lower(): p = Path(s["path"]); break
        return p.read_text("utf-8", errors="ignore")[:12000] if p.exists() else f"Skill '{name}' not found."

    def _security_check(self, text: str) -> Optional[str]:
        for pat in DANGEROUS_SKILL_PATTERNS:
            if re.search(pat, text or "", flags=re.IGNORECASE): return f"Blocked unsafe pattern: {pat}"
        return None

    def skill_manage(self, action: str, name: str, description: str = "", content: str = "", old_string: str = "", new_string: str = "") -> str:
        act = (action or "create").strip().lower(); slug = _slugify(name); folder = self.skills_dir / slug; f = folder / "SKILL.md"
        if act == "delete":
            if folder.exists(): shutil.rmtree(folder); return f"Deleted skill '{slug}'."
            return f"Skill '{slug}' not found."
        if act == "patch":
            if not f.exists(): return f"Skill '{slug}' not found."
            cur = f.read_text("utf-8", errors="ignore")
            if old_string not in cur: return f"Target snippet not found in '{slug}'."
            upd = cur.replace(old_string, new_string, 1); err = self._security_check(upd)
            if err: return err
            f.write_text(upd, encoding="utf-8"); return f"SUCCESS: Patched skill '{slug}'."
        err = self._security_check(content)
        if err: return err
        body = (content or "").strip()
        if not body.startswith("---"):
            desc = (description or f"Reusable skill for {slug}").replace("\n", " ").strip()
            trigs = ", ".join([w for w in slug.split("-") if len(w) >= 3] or [slug])
            body = f"---\nname: {slug}\ndescription: {desc}\ntriggers: [{trigs}]\nversion: 1.0\n---\n\n{body}"
        folder.mkdir(parents=True, exist_ok=True); f.write_text(body + "\n", encoding="utf-8")
        return f"SUCCESS: Saved skill '{slug}' at {f}."

    def _normalize_url(self, url: str) -> List[str]:
        u = url.strip()
        if "github.com" in u and "/blob/" in u: return [u.replace("github.com", "raw.githubusercontent.com").replace("/blob/", "/")]
        if "github.com" in u and "/tree/" in u:
            rb = u.replace("github.com", "raw.githubusercontent.com").replace("/tree/", "/").rstrip("/")
            return [rb + "/SKILL.md", rb + "/skill.md", rb + "/README.md", u]
        if "github.com" in u and u.rstrip("/").count("/") == 4:
            b = u.replace("github.com", "raw.githubusercontent.com").rstrip("/")
            return [b + "/main/SKILL.md", b + "/master/SKILL.md", b + "/main/README.md", u]
        return [u]

    def _read_local_source(self, path: Path) -> str:
        if path.suffix.lower() == ".pdf":
            try:
                from pypdf import PdfReader
                return "\n\n".join((pg.extract_text() or "") for pg in PdfReader(str(path)).pages[:25])[:16000]
            except Exception as e: return f"PDF read error: {e}"
        return path.read_text("utf-8", errors="ignore")[:16000]

    def install_skill_from_source(self, source: str, skill_name: str = "", llm_formatter: Optional[Callable[[str, str], str]] = None) -> str:
        src = (source or "").strip().strip('"').strip("'"); raw_text, inferred_title = "", skill_name.strip(); p = Path(src)
        if not src.startswith(("http://", "https://")) and p.exists() and p.is_file():
            raw_text = self._read_local_source(p); inferred_title = inferred_title or p.stem
        else:
            u = src if src.startswith(("http://", "https://")) else "https://" + src
            for cand in self._normalize_url(u):
                try:
                    data = urllib.request.urlopen(urllib.request.Request(cand, headers={"User-Agent": "Mozilla/5.0"}), timeout=14).read().decode("utf-8", errors="ignore")
                    if "<html" in data[:600].lower():
                        from bs4 import BeautifulSoup
                        soup = BeautifulSoup(data, "html.parser")
                        if not inferred_title and soup.title: inferred_title = soup.title.get_text(" ", strip=True)[:48]
                        for tag in soup(["script", "style", "nav", "footer", "header", "noscript", "svg"]): tag.decompose()
                        raw_text = re.sub(r"\n{3,}", "\n\n", soup.get_text("\n", strip=True))[:14000]
                    else: raw_text = data[:16000]
                    if raw_text.strip(): break
                except Exception: continue
            if not inferred_title:
                segs = [s for s in urllib.parse.urlparse(u).path.split("/") if s and s.lower() not in ("skill.md", "readme.md", "blob", "main", "master")]
                inferred_title = segs[-1] if segs else "web-skill"
        if not raw_text.strip(): return f"Could not read skill content from '{source}'."
        err = self._security_check(raw_text)
        if err: return err
        meta = _parse_frontmatter(raw_text)
        if meta.get("name") and meta.get("description"):
            slug = _slugify(skill_name or meta["name"]); out_md = raw_text.strip()
        else:
            formatted = ""
            if llm_formatter is not None:
                try: formatted = llm_formatter(inferred_title or "custom-skill", raw_text[:10000])
                except Exception: formatted = ""
            if formatted and "---" in formatted:
                meta2 = _parse_frontmatter(formatted); slug = _slugify(skill_name or meta2.get("name") or inferred_title); out_md = formatted.strip()
            else:
                slug = _slugify(skill_name or inferred_title); trigs = ", ".join([w for w in slug.split("-") if len(w) >= 3] or [slug])
                out_md = f"---\nname: {slug}\ndescription: Skill created from {inferred_title}\ntriggers: [{trigs}]\nversion: 1.0\n---\n\n# {inferred_title}\n\n## Procedure & Knowledge\n{raw_text[:10000]}\n"
        folder = self.skills_dir / slug; folder.mkdir(parents=True, exist_ok=True)
        dest = folder / "SKILL.md"; dest.write_text(out_md + "\n", encoding="utf-8")
        return f"SUCCESS: Installed skill '{slug}' at {dest}!"

