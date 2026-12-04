"""Isolated, ordered Telegram sessions with a separate model and cancellation event."""
import copy
import json
import queue
import threading
from pathlib import Path

from brain_nemotron import NemotronBrain
from rag_memory import RAGMemorySystem
import project_tools
from telegram_gateway import command_help


class TelegramTools:
    allowed = {"web_search", "get_system_info", "plan_trip", "recent_earthquakes", "find_place", "atmos_forecast", "world_brief", "world_monitor_news",
               "trek_tools", "trek_action", "place_forecast", "place_globe", "saved_trips", "workspace_create_file", "workspace_read_file",
               "workspace_list_files", "telegram_file"}

    def __init__(self, app, abort):
        self.desktop = copy.copy(app.tools)
        self.desktop.abort_event = self.abort = abort
        self.desktop.on_status = lambda *args: None
        self.gui_lock = app.busy_lock
        self.has_gui = False
        self.allowed = self.allowed | {"whatsapp_web", "set_timer"}

    def get_tool_schemas(self, query=None, force_gui=False):
        return [s for s in self.desktop.get_tool_schemas() if s["function"]["name"] in self.allowed]

    def execute_tool(self, name, args):
        if self.abort.is_set() or name not in self.allowed:
            return {"text":"This action is unavailable in this Telegram session."}
        if name in project_tools.NAMES:
            return {"text":str(project_tools.dispatch(name,args,open_view=False,cancel=self.abort))}
        if name == "whatsapp_web":
            while not self.gui_lock.acquire(timeout=.25):
                if self.abort.is_set(): return {"text":"Telegram task cancelled."}
            try:
                self.has_gui=True
                self.desktop._check_abort()
                return self.desktop.execute_tool(name,args)
            finally:
                self.has_gui=False
                self.gui_lock.release()
        return self.desktop.execute_tool(name,args)


class TelegramSession:
    def __init__(self, app, root):
        self.gateway = app.telegram
        self.abort = threading.Event()
        base = Path(root)/"memory"/"telegram"/self.gateway.owner
        self.memory = RAGMemorySystem(base)
        self.path = base/"session.json"
        self.state = json.loads(self.path.read_text("utf-8")) if self.path.exists() else {}
        tools = TelegramTools(app, self.abort)
        self.brain = NemotronBrain(dict(app.cfg, telegram_channel=True), tools, self.memory, app.skills, self.abort)
        self.brain.model = self.state.get("model", self.brain.model)
        self.gateway.voice_enabled = self.state.get("voice", True)
        self.inbox = queue.Queue(32)
        self.active = ""
        self.status_changed = app.sig.telegram_activity.emit
        self.use(self.state.get("id") or self.memory.create_chat("Telegram"))
        threading.Thread(target=self.work, daemon=True).start()

    def save(self):
        self.state.update(id=self.chat,model=self.brain.model,voice=self.gateway.voice_enabled)
        tmp = self.path.with_suffix(".tmp")
        tmp.write_text(json.dumps(self.state),encoding="utf-8")
        tmp.replace(self.path)

    def use(self, chat):
        self.chat = chat
        self.brain.history = [{"role":m["role"],"content":m["content"]} for m in self.memory.load_chat(chat)]
        self.save()

    def submit(self,text):
        if text.startswith("/"):
            command, *args = text.split(maxsplit=1)
            text = " ".join([command.split("@")[0].lower(), *args])
        if text in ("/help", "/start"):
            self.gateway.reply(command_help(), False)
        elif text == "/stop":
            self.abort.set()
            self.gateway.reply("Stopping the current Telegram task." if self.active else "Telegram is idle.",False)
        elif text in ("/status","/queue"):
            self.gateway.reply(f"{self.active or 'Idle'} · {self.inbox.qsize()} queued · {self.brain.model}",False)
        else:
            try: self.inbox.put_nowait(text)
            except queue.Full: self.gateway.reply("Telegram queue is full.",False)

    def command(self,text):
        cmd, _, arg = text.partition(" ")
        arg=arg.strip()
        if cmd == "/new":
            self.use(self.memory.create_chat("Telegram"))
            return f"Started Telegram session {self.chat}."
        if cmd == "/sessions":
            return "\n".join(str(c["id"])+" · "+str(c["title"]) for c in self.memory.list_chats())
        if cmd == "/resume":
            if arg not in {c["id"] for c in self.memory.list_chats(1000)}: return "Use /sessions and pick a session ID."
            self.use(arg)
            return "Telegram session restored."
        if cmd == "/compact":
            if not self.brain.history: return "This session is empty."
            answer=self.brain.client.chat.completions.create(model=self.brain.model,messages=[
                {"role":"system","content":"Summarize this conversation as handoff notes, retaining decisions, trip IDs and unfinished tasks."},
                {"role":"user","content":json.dumps(self.brain.history,ensure_ascii=False)[-60000:]}])
            summary=answer.choices[0].message.content
            if not summary: return "No summary returned."
            self.use(self.memory.create_chat("Compacted Telegram chat"))
            self.brain.history=[{"role":"assistant","content":summary}]
            self.memory.save_chat_message(self.chat,"assistant",summary)
            return "Compacted. The full earlier session is available in /sessions."
        if cmd == "/model":
            if arg:
                if len(arg)>180 or any(c.isspace() for c in arg): return "Use /model provider/model-id."
                self.brain.model=arg
                self.save()
            return "Telegram NVIDIA model: "+self.brain.model
        if cmd == "/voice":
            if arg in ("on","off"):
                self.gateway.voice_enabled=arg=="on"
                self.save()
            return "Telegram spoken replies: "+("on" if self.gateway.voice_enabled else "off")
        return command_help() if cmd in ("/help", "/start") else "Unknown command.\n" + command_help()

    def work(self):
        while not self.gateway.closed.is_set():
            try: text=self.inbox.get(timeout=1)
            except queue.Empty: continue
            try:
                self.abort.clear()
                self.active=text[:70]
                self.status_changed(self.active)
                if text.startswith("/"):
                    self.gateway.reply(self.command(text),False)
                    continue
                self.memory.save_chat_message(self.chat,"user",text)
                result=self.brain.run_turn(text,lambda *_:None,lambda *_:None,lambda *_:None,lambda *_:None)
                reply=result.get("display") or result.get("speak") or "Task finished."
                self.memory.save_chat_message(self.chat,"assistant",reply)
                self.gateway.reply(reply)
            except Exception as exc:
                self.gateway.reply("Telegram task failed: "+type(exc).__name__,False)
            finally:
                self.active=""
                self.status_changed("")
                self.inbox.task_done()
