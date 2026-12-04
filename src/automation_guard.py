"""Temporary input guard. Hooks are released on F2, timeout or process exit."""
import threading
from pynput import keyboard, mouse


class AutomationGuard:
    def __init__(self, abort):
        self.abort = abort
        self.listeners = []
        self.timeout = None
        self.lock = threading.RLock()

    def start(self):
        with self.lock:
            if self.listeners: return
            def key_filter(msg, data):
                if data.vkCode in (0x71, 0x7B) and not data.flags & 0x10 and msg in (0x100, 0x104):
                    self.cancel()
                    return False
                if not data.flags & 0x10:
                    keys.suppress_event()
            def mouse_filter(msg, data):
                if not data.flags & 1:
                    pointer.suppress_event()
            keys = keyboard.Listener(win32_event_filter=key_filter)
            pointer = mouse.Listener(win32_event_filter=mouse_filter)
            self.listeners = [keys,pointer]
            try:
                for listener in self.listeners: listener.start()
                self.timeout = threading.Timer(120,self.cancel)
                self.timeout.daemon = True
                self.timeout.start()
            except BaseException:
                self.stop()
                raise

    def cancel(self):
        self.stop()
        self.abort()

    def stop(self):
        with self.lock:
            if self.timeout:
                self.timeout.cancel()
                self.timeout=None
            listeners,self.listeners=self.listeners,[]
            for listener in listeners: listener.stop()
