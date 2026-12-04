"""Telegram private-chat gateway for Nexa."""
import asyncio
import getpass
import io
import os
import threading
from pathlib import Path

import httpx
from dotenv import set_key

# One catalog drives both the native command picker and /help.
COMMANDS = {
    'start': ('', 'Welcome and available commands'), 'help': ('', 'Browse all commands'),
    'new': ('', 'Start a fresh chat'), 'compact': ('', 'Summarize the current chat'),
    'sessions': ('', 'List saved chats'), 'resume': ('ID', 'Resume a saved chat'),
    'model': ('[model-id]', 'Show or change the NVIDIA model'), 'voice': ('[on|off]', 'Show or change spoken replies'),
    'status': ('', 'Show the current task'), 'queue': ('', 'Show queued task count'),
    'stop': ('', 'Cancel the active task'),
}

def command_help():
    lines = [f"/{cmd}" + (f" {arg}" if arg else "") + f" — {desc}" for cmd, (arg, desc) in COMMANDS.items()]
    return "Nexa commands\n" + "\n".join(lines)

ROOT = Path(__file__).resolve().parent.parent


class TelegramGateway:
    def __init__(self, on_message):
        self.token = os.getenv("TELEGRAM_BOT_TOKEN", "")
        self.owner = os.getenv("TELEGRAM_OWNER_ID", "")
        self.voice_enabled = True
        self.on_message = on_message
        from concurrent.futures import ThreadPoolExecutor
        self.transcriber = ThreadPoolExecutor(max_workers=1)
        self.closed = threading.Event()

    def api(self, method, **kwargs):
        response = httpx.post(f"https://api.telegram.org/bot{self.token}/{method}", timeout=40, **kwargs)
        if not response.is_success:
            raise RuntimeError(f"Telegram {method} failed (HTTP {response.status_code})")
        return response.json()["result"]

    def start(self):
        if self.token and self.owner.isdecimal():
            threading.Thread(target=self.poll, daemon=True).start()

    def poll(self):
        self._menu_ready = False
        offset = 0
        while not self.closed.is_set():
            try:
                if not self._menu_ready:
                    try:
                        self.api("setMyCommands", json={"commands":[{"command":k, "description":v[1]} for k,v in COMMANDS.items()],
                                                        "scope":{"type":"chat","chat_id":self.owner}})
                        self.api("setChatMenuButton", json={"chat_id":self.owner,"menu_button":{"type":"commands"}})
                        self._menu_ready = True
                    except Exception as exc:
                        print("Telegram command registration:", type(exc).__name__)
                updates = self.api("getUpdates", json={"offset": offset, "timeout": 25, "allowed_updates": ["message"]})
                for update in updates:
                    offset = update["update_id"] + 1
                    msg = update.get("message", {})
                    chat = msg.get("chat", {})
                    if chat.get("type") != "private" or str(chat.get("id")) != self.owner or str(msg.get("from", {}).get("id")) != self.owner:
                        continue
                    if msg.get("text"):
                        self.on_message(msg["text"])
                    elif msg.get("voice"):
                        self.transcriber.submit(self.voice_message, msg["voice"])
                    else:
                        self.reply("Please send your request as text.", False)
            except Exception:
                self.closed.wait(5)

    def voice_message(self, voice):
        try:
            text=self.transcribe(voice)
            self.reply("Heard: "+text, False)
            self.on_message(text)
        except Exception as exc:
            self.reply("Voice transcription failed ("+type(exc).__name__+"). Check NVIDIA access and the voice-note duration (up to two minutes).",False)

    def transcribe(self, voice):
        import riva.client
        if voice.get("duration", 0) > 120:
            raise ValueError("Voice note exceeds two minutes")
        entry = self.api("getFile", json={"file_id": voice["file_id"]})
        audio = httpx.get(f"https://api.telegram.org/file/bot{self.token}/{entry['file_path']}", timeout=20)
        audio.raise_for_status()
        auth = riva.client.Auth(uri="grpc.nvcf.nvidia.com:443", use_ssl=True, metadata_args=[
            ["function-id", "b702f636-f60c-4a3d-a6f4-f3568c13bd7d"],
            ["authorization", "Bearer " + os.environ["NVIDIA_API_KEY"]]])
        import subprocess
        import imageio_ffmpeg
        decoded = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v","error","-i","pipe:0","-t","120","-ac","1","-ar","16000","-f","s16le","pipe:1"],
                                 input=audio.content, capture_output=True, timeout=25, check=True,
                                 creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        config = riva.client.RecognitionConfig(encoding=riva.client.AudioEncoding.LINEAR_PCM,
            sample_rate_hertz=16000, language_code="multi", max_alternatives=1)
        result = riva.client.ASRService(auth).offline_recognize(decoded.stdout, config, future=True).result(timeout=45)
        transcript = " ".join(part.alternatives[0].transcript for part in result.results if part.alternatives).strip()
        if not transcript:
            raise ValueError("No speech captured")
        return transcript

    def reply(self, text, voice=True):
        def deliver():
            try:
                for start in range(0, len(text), 2000):
                    self.api("sendMessage", json={"chat_id": self.owner, "text": text[start:start+2000]})
                if voice and self.voice_enabled and text:
                    import edge_tts
                    async def synthesize():
                        data = io.BytesIO()
                        async for part in edge_tts.Communicate(text[:1500], "en-US-AvaNeural").stream():
                            if part["type"] == "audio":
                                data.write(part["data"])
                        return data.getvalue()
                    data = asyncio.run(synthesize())
                    self.api("sendVoice", data={"chat_id": self.owner}, files={"voice": ("reply.mp3", data, "audio/mpeg")})
            except Exception as exc:
                print("Telegram delivery failed:", type(exc).__name__)
        threading.Thread(target=deliver, daemon=True).start()

    def send_file(self, path):
        if not self.token or not self.owner.isdecimal():
            return "Choose Set up Telegram in the Nexa tray menu first."
        with path.open("rb") as handle:
            self.api("sendDocument", data={"chat_id": self.owner}, files={"document": (path.name, handle)})
        return f"Delivered {path.name} to your Telegram chat."


if __name__ == "__main__":
    # Installed applications store configuration beside the desktop launcher.
    token = getpass.getpass("BotFather token (hidden): ").strip()
    owner = input("Authorized numeric Telegram user ID: ").strip()
    if not owner.isdecimal() or not token:
        raise SystemExit("A bot token and numeric private user ID are required.")
    gateway = TelegramGateway(None)
    gateway.token = token
    identity = gateway.api("getMe")
    set_key(str(ROOT / ".env"), "TELEGRAM_BOT_TOKEN", token)
    set_key(str(ROOT / ".env"), "TELEGRAM_OWNER_ID", owner)
    print(f"Configured @{identity['username']}. Restart Nexa and message the bot privately.")
