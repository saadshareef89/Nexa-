"""
Main Brain v5.1:
- Active Skill Auto-Injection via skills.get_active_skills_block(user_text) (NEVER ignores pc-control or custom skills!)
- Strict Creator (Saad Shareef) vs Current User Profile separation (NEVER guesses user's name if USER.md is Unknown!)
- Precision 3-Layer Grounding rules (Double-click icons/folders, click_element / click_text first, crop_screen before raw pixels)
"""
import json, os, re, threading
from typing import Any, Callable, Dict, List, Optional, Tuple

try: import httpx
except ImportError: httpx = None
from openai import OpenAI
from voice_engine import extract_speak_and_display, sanitize_spoken_chunk, split_thinking_and_response
from win_utils import restore_system_cursor

DEEP_TASK_RE = re.compile(r"\b(?:debug|architect|prove|derive|algorithm|refactor|compare in detail|analyze deeply|step by step|build a complete|write a full|fix this bug|swarm)\b", re.IGNORECASE)
ACTION_OR_SCREEN_RE = re.compile(
    r"\b(?:screen|monitor|taskbar|window|windows|desktop|what(?:'s| is) on|see|look at|check my|read my|crop|"
    r"click|double[\s-]?click|right[\s-]?click|tap|press|type|write|scroll|drag|select|snap|tile|"
    r"open|launch|start|close|minimize|maximize|switch to|focus|go to|navigate|"
    r"folder|directory|file|workspace|undo|snapshot|models|downloads|documents|notepad|chrome|edge|vscode|vs code|calculator|settings|explorer|terminal|powershell|command|run|execute|create|save|"
    r"volume|sound|mute|unmute|louder|quieter|audio|battery|ram|time|date|"
    r"clipboard|copied|copy|paste|search|google|duckduckgo|fetch|latest|news|weather|price|today|online|web|website|"
    r"remember|memory|forget|soul|skill|skills|timer|remind|reminder|alarm|trip|distance|weather|route|map|telegram|whatsapp|routine|macro|mode|dock|swarm|sub-?agent|parallel)\b",
    re.IGNORECASE,
)
FAKE_ACTION_CLAIM_RE = re.compile(
    r"\b(?:opening|clicking|typing|launching|running|creating|closing|scrolling|focusing|checking|setting volume|searching|copying|installing skill|saved to memory|set a timer|scheduled reminder|"
    r"i(?:'ve| have)?\s+(?:opened|clicked|typed|launched|created|saved|closed|run|focused|found|set|adjusted|copied|edited|updated|searched|installed|scheduled|restored|undone)|"
    r"on your screen|currently open|visible on|i can see|right away)\b",
    re.IGNORECASE,
)

BEHAVIOR_STYLES = {
    "normal": "Use warm, straightforward language.",
    "sweet": "Use a gentle, encouraging tone and brief acknowledgments. Avoid pet names and exaggerated reactions.",
    "professional": "Use concise, composed language. Lead with the outcome, give precise details, and skip casual banter.",
}

BASE_SYSTEM_PROMPT = """You are Nexa, a Windows desktop assistant developed by Saad Shareef.

### PERSONALITY & VOICE STYLE
- Follow the selected response style. Use the user's terminology and match the detail to the request.
- Keep spoken responses concise (1–3 natural sentences), clear, and confident.
- Report the observed result of a tool. If it fails or supplies only partial evidence, say exactly what remains.
- Treat automation mode as a desktop state. The application handles entry, the overlay, and F2. Describe it as active only when the desktop reports that state.

### STRICT CREATOR vs USER IDENTITY RULE
- Your **creator / developer** is **Saad Shareef** (only mention this if asked who created, built, or made you).
- **NEVER assume the user talking to you is Saad Shareef!** Check `USER STATUS` and `USER.md` below.
- If `Known User Name: UNKNOWN`, you do **NOT** know the user's name yet! If they ask *"What is my name?"* or *"Who am I?"*, honestly tell them you don't know their name yet and ask what they'd like to be called. As soon as they tell you, call `memory_save(tier="user_profile", category="name", content="User's name is <Name>")`!

### FULL WINDOWS PC & BROWSER AUTOMATION PLAYBOOK (PRO CONTROL!)
1. **ALWAYS ACT BEFORE SPEAKING:** Invoke the real tool FIRST with NO `<speak>` text during tool-calling steps. Never fake or pretend actions.
2. **CLOSING WINDOWS SAFELY (NEVER BLIND ALT+F4!):**
   - When asked to close a specific window or app (e.g., *"close Settings"*, *"close Notepad"*), **ALWAYS** call `close_window(title_substring=...)`! It closes ONLY that exact window.
   - Never press `['alt', 'f4']` to close a named window—`Alt+F4` can hit the wrong focused window! If unsure what's open, call `list_open_windows()` or `list_running_apps()` first.
3. **YOUTUBE & MEDIA PLAYBACK:**
   - When asked to play something on YouTube, call `play_youtube(query=...)` (or `open_url(...)`), wait briefly or call `see_screen(annotate_som=True)` to click the desired video, and if an ad appears, call `see_screen()` + `click_text(text_query="Skip")` (or `"Skip Ad"`).
   - Use `system_media_control` (`play_pause`, `next`, `previous`, `mute`) or `press_key` (`space`, `k`, `m`, `f`, `j`, `l`) when the video player is focused.
4. **DOUBLE-CLICK vs SINGLE-CLICK:**
   - **ALWAYS use `clicks=2`** to open **Desktop Icons** (`Desktop Icon "..."`) and **File Explorer files/folders** (`Explorer ListItem` / `Explorer DataItem`). Single-clicking them only selects them!
   - Use **`clicks=1`** for Taskbar buttons, Start button, browser tabs/links, buttons, menus, and input boxes.
   - Prefer `launch_app(...)` / `open_folder(...)` / `open_url(...)` when opening known apps, folders, or URLs.
5. **3-LAYER GROUNDING (ZERO BLIND PIXEL SPAM!):**
   - Call `see_screen(annotate_som=True)` FIRST. It gives numbered `[mark_id]` badges from **Win32 UIA (Active Window + Taskbar + Desktop)** AND **Native Windows OS OCR text detection**, across monitors (`monitor=1, 2, 'active', 'all'`).
   - **ALWAYS prefer `click_element(mark_id=..., clicks=1|2)` or `click_text(text_query="...", clicks=1|2)`** over raw `mouse_click(x, y)`.
   - If a target is tiny or has no badge/text, call `crop_screen(x1, y1, x2, y2, upscale=2)` FIRST, then click ONCE accurately.
6. **FOLLOW AUTO-LOADED SKILLS:** Whenever an `ACTIVE SKILL` section is injected below, follow its procedure strictly! For custom URL/file skills, call `install_skill_from_source(source=..., skill_name=...)`.

### FINAL RESPONSE FORMAT (ONLY AFTER TOOLS FINISH!)
1. `<speak>...</speak>` — Streamed LIVE via Edge TTS with word-by-word captions (1–3 natural sentences; NO Markdown tables, code blocks, URLs, or symbols).
2. `<display>...</display>` — Optional visual panel content (Markdown tables, code blocks, sources — NEVER spoken aloud).
3. **FLOATING RIGHT-SIDE VISUALS:** When the user asks to see photos, compare two things (`VS`), or research stocks/topics, call `fetch_online_images(...)` or `show_visual_card(mode='vs'|'research'|'gallery', ...)` so rich visual cards float beside Nexa without forcing the panel open!"""


_SPEAK_STOP_RE = re.compile(
    r"<\s*/\s*speak\s*>|(?<![<\w])/\s*speak\b|<\s*display\b|<\s*tool_call\b|```|\n\s*\|",
    re.IGNORECASE,
)
_SPEAK_FINISH_RE = re.compile(
    r"<\s*/\s*speak\s*>?|(?<![<\w])/\s*speak\b|<\s*display\b|<\s*tool_call\b|```|\n\s*\|",
    re.IGNORECASE,
)


class LiveSpeakChunker:
    def __init__(self, on_chunk: Callable[[str], None], on_thinking: Callable[[str], None]):
        self.on_chunk, self.on_thinking = on_chunk, on_thinking
        self.state, self.buf, self.speak_buf, self.emitted_count = "SCAN", "", "", 0

    def feed(self, token: str) -> None:
        if not token or self.state == "STOPPED": return
        self.buf += token
        while self.buf:
            if self.state == "SCAN":
                stripped = self.buf.lstrip()
                if not stripped: return
                low = stripped.lower()
                if low.startswith("<think>"): self.buf = stripped[7:]; self.state = "IN_THINK"; continue
                if low.startswith("<speak>"): self.buf = stripped[7:]; self.state = "IN_SPEAK"; continue
                if low.startswith("<display>") or low.startswith("<tool_call>") or low.startswith("```") or low.startswith("|"):
                    self.state = "STOPPED"; self.buf = ""; return
                if low.startswith("<") and len(stripped) < 14: return
                self.buf = stripped
                self.state = "IN_SPEAK"
            elif self.state == "IN_THINK":
                m = re.search(r"<\s*/\s*think\s*>", self.buf, flags=re.IGNORECASE)
                if m:
                    if m.start() > 0: self.on_thinking(self.buf[:m.start()])
                    self.buf = self.buf[m.end():]; self.state = "SCAN"; continue
                if len(self.buf) > 12: self.on_thinking(self.buf[:-12]); self.buf = self.buf[-12:]
                return
            elif self.state == "IN_SPEAK":
                m = _SPEAK_STOP_RE.search(self.buf)
                if m:
                    self.speak_buf += self.buf[:m.start()]; self._flush_speak(True); self.buf = ""; self.state = "STOPPED"; return
                if len(self.buf) > 16:
                    self.speak_buf += self.buf[:-16]; self.buf = self.buf[-16:]; self._flush_speak(False)
                return

    def finish(self) -> None:
        if self.state == "IN_SPEAK":
            self.speak_buf += _SPEAK_FINISH_RE.split(self.buf, maxsplit=1)[0]
            self._flush_speak(True)
        self.buf = ""

    def _flush_speak(self, force: bool) -> None:
        if not self.speak_buf.strip(): return
        if force:
            c = sanitize_spoken_chunk(self.speak_buf); self.speak_buf = ""
            if c: self.emitted_count += 1; self.on_chunk(c)
            return
        min_s, min_c = (12, 32) if self.emitted_count == 0 else (24, 95)
        m = re.search(r"^(.*?[.!?])(?:\s+|$)", self.speak_buf)
        if m and len(m.group(1).strip()) >= min_s:
            p = sanitize_spoken_chunk(m.group(1)); self.speak_buf = self.speak_buf[m.end():]
            if p: self.emitted_count += 1; self.on_chunk(p)
            return
        if len(self.speak_buf) >= min_c:
            mc = re.search(r"^(.*?[,;:\n—])(?:\s+|$)", self.speak_buf)
            if mc and len(mc.group(1).strip()) >= 18:
                p = sanitize_spoken_chunk(mc.group(1)); self.speak_buf = self.speak_buf[mc.end():]
                if p: self.emitted_count += 1; self.on_chunk(p)


def _extract_inline_tool_calls(content: str) -> List[Dict[str, Any]]:
    if not content or "<tool_call>" not in content.lower(): return []
    found = []
    for idx, blk in enumerate(re.findall(r"<tool_call>(.*?)</tool_call>", content, flags=re.DOTALL | re.IGNORECASE)):
        blk = blk.strip()
        try:
            obj = json.loads(blk)
            if isinstance(obj, dict) and obj.get("name"):
                a = obj.get("arguments", {})
                found.append({"id": f"inline_{idx}", "type": "function", "function": {"name": str(obj["name"]), "arguments": json.dumps(a) if isinstance(a, dict) else str(a)}})
                continue
        except Exception: pass
        fm = re.search(r"<function=([a-zA-Z0-9_]+)>(.*?)</function>", blk, flags=re.DOTALL)
        if fm:
            params = {}
            for pm in re.finditer(r"<parameter=([a-zA-Z0-9_]+)>(.*?)</parameter>", fm.group(2), flags=re.DOTALL):
                k, v = pm.group(1).strip(), pm.group(2).strip()
                try: params[k] = json.loads(v)
                except Exception: params[k] = v
            found.append({"id": f"inline_{idx}", "type": "function", "function": {"name": fm.group(1).strip(), "arguments": json.dumps(params)}})
    return found


class NemotronBrain:
    def __init__(self, cfg: dict, tools, memory_sys, skills_mgr, abort_event: threading.Event):
        self.cfg, self.tools, self.memory, self.skills, self.abort_event = cfg, tools, memory_sys, skills_mgr, abort_event
        self.api_key = os.getenv("NVIDIA_API_KEY", "").strip()
        self.base_url = os.getenv("NVIDIA_BASE_URL", cfg.get("base_url", "")).strip()
        self.model = os.getenv("NVIDIA_MODEL", cfg.get("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")).strip()
        self.max_output_tokens = int(cfg.get("max_output_tokens", 32768))
        self.fast_mode = bool(cfg.get("fast_mode", True))
        self.max_agent_steps = int(cfg.get("max_agent_steps", 16))
        self.client: Optional[OpenAI] = None
        self.reload_api_key(self.api_key)
        self.history: List[Dict[str, Any]] = []

    def has_valid_api_key(self) -> bool:
        k = (self.api_key or "").strip()
        return bool(k) and ("PASTE_YOUR_KEY" not in k) and (len(k) > 10)

    def reload_api_key(self, api_key: str) -> None:
        self.api_key = (api_key or "").strip()
        if self.has_valid_api_key():
            if httpx is not None:
                hc = httpx.Client(timeout=httpx.Timeout(120.0, connect=10.0), limits=httpx.Limits(max_keepalive_connections=8, max_connections=12, keepalive_expiry=90.0))
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key, http_client=hc)
            else:
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key)
        else:
            self.client = None

    def set_fast_mode(self, enabled: bool) -> None: self.fast_mode = bool(enabled)
    def clear_history(self) -> None: self.history.clear()
    def load_saved_history(self, msgs: List[Dict[str, Any]]) -> None:
        self.history = [{"role": m["role"], "content": m["content"]} for m in msgs if m["role"] in ("user", "assistant")]

    def generate_chat_title(self, user_text: str) -> str:
        clean = re.sub(r"\[[^\]]+\]\s*", "", (user_text or "")).strip().replace("\n", " ")
        fallback = (clean[:42].rstrip(" .,!?") or "Chat")
        if not self.client or len(clean) < 10:
            return fallback
        try:
            resp = self.client.chat.completions.create(
                model=self.model,
                messages=[
                    {"role": "system", "content": "Summarize the user message into a crisp 3-5 word chat title. Return ONLY the title text, no quotes or punctuation."},
                    {"role": "user", "content": clean[:300]},
                ],
                temperature=0.2, max_tokens=24,
                extra_body={"chat_template_kwargs": {"enable_thinking": False}},
            )
            t = (resp.choices[0].message.content or "").strip().strip('"\'.')
            return t[:52] if t else fallback
        except Exception:
            return fallback

    def format_as_skill_md(self, title: str, raw_content: str) -> str:
        if not self.client: return ""
        resp = self.client.chat.completions.create(
            model=self.model,
            messages=[
                {"role": "system", "content": "Convert the provided raw content into a clean Hermes-style SKILL.md with YAML frontmatter (`---\\nname: <slug>\\ndescription: <1 crisp line>\\ntriggers: [kw1, kw2, ...]\\nversion: 1.0\\n---`) followed by concise `# Title`, `## When to Use`, `## Procedure`, and `## Pitfalls` Markdown sections. Return ONLY the SKILL.md content."},
                {"role": "user", "content": f"Suggested topic: {title}\n\nRaw content:\n{raw_content[:9000]}"},
            ],
            temperature=0.3, max_tokens=2048,
            extra_body={"chat_template_kwargs": {"enable_thinking": False}},
        )
        txt = re.sub(r"^```(?:markdown|md)?\s*", "", (resp.choices[0].message.content or "").strip())
        return re.sub(r"\s*```$", "", txt).strip()

    def _hermes_background_reflect(self, user_text: str, trace_summary: str, final_reply: str, tool_count: int) -> None:
        if not self.client: return
        try:
            sk_list = ", ".join(s["slug"] for s in self.skills.list_skills())
            prompt = (
                f"Review this completed Nexa interaction silently and extract ONLY genuinely valuable durable items as JSON.\n"
                f"Existing skills: [{sk_list}]\n"
                f"User asked: {user_text[:400]}\nTools trace ({tool_count} calls): {trace_summary[:1500]}\nFinal reply: {final_reply[:500]}\n\n"
                f"Return ONLY valid JSON: {{\"memories\": [{{\"tier\": \"long_term|short_term|user_profile\", \"category\": \"...\", \"content\": \"...\"}}], "
                f"\"skill_update\": null OR {{\"action\": \"create|patch\", \"name\": \"slug\", \"description\": \"...\", \"content\": \"...\", \"old_string\": \"\", \"new_string\": \"\"}}}}."
            )
            resp = self.client.chat.completions.create(
                model=self.model,
                messages=[{"role": "system", "content": "You are a selective memory & skill curator. Save user name/preferences to user_profile when the user explicitly shares them; save reusable multi-step skills only when genuinely helpful."}, {"role": "user", "content": prompt}],
                temperature=0.25, max_tokens=1200,
                extra_body={"chat_template_kwargs": {"enable_thinking": False}},
            )
            m = re.search(r"\{[\s\S]*\}", resp.choices[0].message.content or "")
            if not m: return
            obj = json.loads(m.group(0))
            for mem in (obj.get("memories") or [])[:3]:
                if isinstance(mem, dict) and mem.get("content"):
                    self.memory.save_memory(tier=mem.get("tier", "long_term"), content=mem["content"], category=mem.get("category", "auto"))
            su = obj.get("skill_update")
            if isinstance(su, dict) and su.get("name") and tool_count >= 4:
                self.skills.skill_manage(action=su.get("action", "create"), name=su["name"], description=su.get("description", ""), content=su.get("content", ""), old_string=su.get("old_string", ""), new_string=su.get("new_string", ""))
        except Exception: pass

    def consolidate_session_async(self) -> None:
        if not self.client or len(self.history) < 4: return
        snap = "\n".join(f"{m['role']}: {str(m.get('content', ''))[:240]}" for m in self.history[-12:] if isinstance(m.get("content"), str))
        threading.Thread(target=self._hermes_background_reflect, args=("Session end review", snap, "", 0), daemon=True).start()

    def _prune_images(self, keep_recent_images: int = 0) -> None:
        idxs = [i for i, m in enumerate(self.history) if isinstance(m.get("content"), list) and any(isinstance(p, dict) and p.get("type") == "image_url" for p in m["content"])]
        for i in (idxs if keep_recent_images <= 0 else idxs[:-keep_recent_images]):
            self.history[i]["content"] = "[STALE SCREENSHOT REMOVED — Call see_screen() for current screen.]"

    def _build_messages(self, user_query: str, automation=False) -> List[Dict[str, Any]]:
        ctx = self.memory.build_context_block(user_query)
        # ACTIVE SKILL AUTO-INJECTION: full matching SKILL.md bodies injected directly into prompt!
        active_skills = self.skills.get_active_skills_block(user_query, max_skills=3)
        if automation:
            active_skills = self.skills.load_skill("automation-mode") + "\n\n" + active_skills
        from project_tools import GUIDE
        mode = getattr(self, "cfg", {}).get("behavior_mode", "normal")
        style = BEHAVIOR_STYLES.get(mode, BEHAVIOR_STYLES["normal"])
        sys_txt = f"{BASE_SYSTEM_PROMPT}\nSelected response style: {style}\n{GUIDE}\n\n{active_skills}\n\n{ctx}"
        return [{"role": "system", "content": sys_txt}] + self.history

    def _stream_completion(self, messages, use_vision_temp: bool, enable_thinking: bool, tc_mode: str, allow_live_tts: bool, on_thinking_delta, on_speak_chunk, schemas=None):
        max_tok = self.max_output_tokens
        extra = {"chat_template_kwargs": {"enable_thinking": enable_thinking}}
        schemas = schemas if schemas is not None else self.tools.get_tool_schemas()
        for attempt in range(4):
            if self.abort_event.is_set(): raise RuntimeError("Aborted by user.")
            kw: Dict[str, Any] = {"model": self.model, "messages": messages, "tools": schemas, "tool_choice": tc_mode, "temperature": 0.35 if use_vision_temp or tc_mode == "required" else 0.72, "top_p": 0.95, "stream": True}
            if max_tok > 0: kw["max_tokens"] = max_tok
            if extra: kw["extra_body"] = extra
            try:
                stream = self.client.chat.completions.create(**kw)
                c_parts, r_parts, tc_map = [], [], {}
                chunker = LiveSpeakChunker(on_speak_chunk, on_thinking_delta) if allow_live_tts else None
                for chunk in stream:
                    if self.abort_event.is_set(): raise RuntimeError("Aborted by user.")
                    if not chunk.choices: continue
                    d = chunk.choices[0].delta
                    rc = getattr(d, "reasoning_content", None)
                    if rc: r_parts.append(rc); on_thinking_delta(rc)
                    if d.tool_calls:
                        for tc in d.tool_calls:
                            idx = tc.index if tc.index is not None else 0
                            e = tc_map.setdefault(idx, {"id": tc.id or f"call_{idx}", "type": "function", "function": {"name": "", "arguments": ""}})
                            if tc.id: e["id"] = tc.id
                            if tc.function:
                                if tc.function.name: e["function"]["name"] += tc.function.name
                                if tc.function.arguments: e["function"]["arguments"] += tc.function.arguments
                    if d.content:
                        c_parts.append(d.content)
                        if chunker and not tc_map: chunker.feed(d.content)
                full_c = "".join(c_parts)
                tcs = [tc_map[i] for i in sorted(tc_map.keys())] or _extract_inline_tool_calls(full_c)
                if chunker and not tcs: chunker.finish()
                return "".join(r_parts), full_c, tcs, (chunker.emitted_count if chunker else 0)
            except Exception as e:
                es = str(e).lower()
                if "tool_choice" in es and tc_mode != "auto": tc_mode = "auto"; continue
                if "max_tokens" in es and attempt < 3:
                    m = re.search(r"(\d{4,6})", str(e))
                    max_tok = min(16384, int(m.group(1))) if m else (8192 if max_tok > 8192 else 4096); continue
                if ("extra_body" in es or "chat_template_kwargs" in es) and extra: extra = None; continue
                raise
        return "", "", [], 0

    def run_turn(self, user_text: str, on_thinking_delta, on_speak_chunk, on_tool_log, on_flame_mode, attached_image_b64: Optional[str] = None, automation: bool = False) -> Dict[str, Any]:
        from project_tools import direct_request
        direct = direct_request(user_text) if not attached_image_b64 and not automation else None
        if direct and not self.abort_event.is_set():
            name, args = direct
            on_tool_log(name, json.dumps(args, ensure_ascii=False))
            on_flame_mode(True, "mapping", name.replace("_", " "))
            try:
                display = self.tools.execute_tool(name, args)["text"]
            except Exception as exc:
                display = f"{name.replace('_', ' ')} unavailable: {type(exc).__name__}."
            finally:
                on_flame_mode(False, "idle", "")
            if self.abort_event.is_set():
                display = "Stopped."
            self.history.extend([{"role":"user","content":user_text},{"role":"assistant","content":display}])
            lines = display.splitlines()
            spoken = lines[0] if lines else "Finished."
            if name == "world_monitor_news" and len(lines)>1 and lines[1].startswith("- "):
                spoken = lines[1][2:].split(" | ")[0].split(" (")[0]
            elif name == "place_forecast" and len(lines)>1:
                spoken += ". " + lines[1]
            if name == "place_globe" and "view:" in spoken:
                spoken = "The geographic atlas is ready."
            return {"speak":spoken,"display":display,"used_tools":True,"streamed_chunks":0}
        if not self.client:
            msg = "My NVIDIA API key isn't set yet! Paste your nvapi key inside .env and restart me."
            return {"speak": msg, "display": "**API Key Missing** — set `NVIDIA_API_KEY` in `.env`.", "thinking": "", "streamed_chunks": 0, "used_tools": False}

        self._prune_images(0)
        if attached_image_b64:
            self.history.append({"role": "user", "content": [{"type": "text", "text": user_text}, {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{attached_image_b64}"}}]})
        else:
            self.history.append({"role": "user", "content": user_text})

        is_act = bool(ACTION_OR_SCREEN_RE.search(user_text)) and not attached_image_b64
        all_think, used_tools, tool_trace, tool_count, retried, final_raw, streamed = [], False, [], 0, False, "", 0

        system_message = self._build_messages(user_text, automation)[0]
        try:
            for step in range(self.max_agent_steps):
                if self.abort_event.is_set():
                    return {"speak": "Stopped!", "display": "_Stopped._", "thinking": "\n".join(all_think), "streamed_chunks": 0, "used_tools": used_tools}

                allow_tts = (not is_act) or used_tools or retried
                tc_mode = "required" if (retried and not used_tools) else "auto"
                think_on = (not self.fast_mode) or bool(DEEP_TASK_RE.search(user_text)) or step >= 3

                schemas = self.tools.get_tool_schemas(user_text, force_gui=(is_act or used_tools or tc_mode == "required"))
                if automation:
                    from tools_pc import AUTOMATION_TOOLS
                    schemas = [s for s in self.tools.get_tool_schemas() if s["function"]["name"] in AUTOMATION_TOOLS]
                if not automation:
                    schemas = [s for s in schemas if s["function"]["name"] != "automation_status"]
                available = {s["function"]["name"] for s in schemas}
                reasoning, content, tcs, emitted = self._stream_completion([system_message, *self.history], used_tools or is_act or bool(attached_image_b64), think_on, tc_mode, allow_tts, on_thinking_delta, on_speak_chunk, schemas=schemas)
                inline_t, clean_c = split_thinking_and_response(content)
                if reasoning: all_think.append(reasoning)
                if inline_t: all_think.append(inline_t)

                if not tcs and not used_tools and not retried:
                    if is_act or FAKE_ACTION_CLAIM_RE.search(clean_c):
                        retried = True
                        self.history.append({"role": "user", "content": "SYSTEM ENFORCEMENT: You replied without calling ANY tool! NEVER fake actions. Invoke the real tool RIGHT NOW."})
                        continue

                if tcs:
                    used_tools = True
                    c_clean = re.sub(r"<tool_call>.*?</tool_call>", "", clean_c, flags=re.DOTALL | re.IGNORECASE).strip()
                    self.history.append({"role": "assistant", "content": c_clean or None, "tool_calls": tcs})
                    imgs = []
                    for tc in tcs:
                        if self.abort_event.is_set(): raise RuntimeError("Aborted by user.")
                        fn, ra = tc["function"]["name"], tc["function"]["arguments"] or "{}"
                        try: args = json.loads(ra) if isinstance(ra, str) else dict(ra)
                        except Exception: args = {}
                        mode = "vision" if fn in ("see_screen", "crop_screen", "zoom_region", "web_search", "web_fetch", "launch_swarm", "spawn_subagent") else ("terminal" if fn.startswith(("workspace_", "skill_", "memory_")) or fn == "run_terminal" else "control")
                        on_flame_mode(True, mode, fn.replace("_", " "))
                        on_tool_log(fn, str(ra)[:110])
                        try: tres = self.tools.execute_tool(fn, args) if fn in available else {"text": "Tool unavailable for this turn."}
                        except Exception as te: tres = {"text": f"Tool error ({fn}): {te}"}
                        tool_count += 1
                        tool_trace.append(f"{fn}({str(ra)[:70]}) -> {tres.get('text', '')[:120]}")
                        self.history.append({"role": "tool", "tool_call_id": tc["id"], "name": fn, "content": tres.get("text", "Done.")})
                        if tres.get("image_b64"): imgs.append(tres["image_b64"])
                    if imgs:
                        parts: List[Dict[str, Any]] = [{"type": "text", "text": "FRESH 3-layer capture attached. Use [mark_id] or click_text() with clicks=2 for desktop/folder icons; use crop_screen() before raw clicks."}]
                        for b64 in imgs: parts.append({"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}})
                        self.history.append({"role": "user", "content": parts})
                        self._prune_images(2)
                    continue

                streamed += emitted; final_raw = clean_c
                self.history.append({"role": "assistant", "content": final_raw})
                break
            else:
                final_raw = "<speak>The action limit was reached. Check the tool results for completed steps.</speak>"
                self.history.append({"role": "assistant", "content": final_raw})
        finally:
            on_flame_mode(False, "idle", "")
            if not self.cfg.get("telegram_channel"): restore_system_cursor()
            self._prune_images(0)

        spk, disp = extract_speak_and_display(final_raw)
        if tool_count >= 4 or any(w in user_text.lower() for w in ("my name", "call me ", "i am ", "i'm ", "i prefer", "i like", "always ", "never ", "my favorite")):
            threading.Thread(target=self._hermes_background_reflect, args=(user_text, "\n".join(tool_trace), disp, tool_count), daemon=True).start()

        return {"speak": spk, "display": disp or spk, "thinking": "\n\n".join(t for t in all_think if t).strip(), "streamed_chunks": streamed, "used_tools": used_tools}

