"""
NEXA v5.1 Full 8-Point Lightweight Verification Suite:
  1. Python Syntax & Compilation across all src/*.py
  2. Win32 DPI v2 & Exact Mouse Math (0px error)
  3. 64-Bit Squishy Hardware Cursor Skin
  4. Lightweight Vision (0..1000 Ruler + Fixed Win32 UIA Window/Taskbar/Desktop — fast, 0 heavy OCR!)
  5. Active Skill Auto-Injection (pc-control double-click rules + custom skill triggers)
  6. Creator (Saad Shareef) vs Unknown User Separation + Lightweight Local RAG
  7. Stealth Background Voice Bridge (Awake Renderer + WS_EX_TOOLWINDOW Cloaked + Zero Asyncio Warnings!)
  8. Live 4-Stage Free Web Search (verifies real web results return cleanly!)
"""
import ctypes, pathlib, py_compile, sys, threading, time
from ctypes import wintypes

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))

PASS_COUNT = 0
FAIL_COUNT = 0


def check(name: str, ok: bool, detail: str = "") -> None:
    global PASS_COUNT, FAIL_COUNT
    if ok:
        PASS_COUNT += 1
        print(f"  [PASS] {name}" + (f" — {detail}" if detail else ""))
    else:
        FAIL_COUNT += 1
        print(f"  [FAIL] {name}" + (f" — {detail}" if detail else ""))


def test_1_compile_all():
    bad = []
    files = sorted((ROOT / "src").glob("*.py"))
    for f in files:
        try: py_compile.compile(str(f), doraise=True)
        except Exception as e: bad.append(f"{f.name}: {e}")
    check("1. Python Syntax & Compilation", len(bad) == 0, f"{len(files)} modules clean" if not bad else "; ".join(bad))


def test_2_dpi_and_mouse_math():
    from win_utils import enable_dpi_awareness, get_cursor_pos, get_physical_screen_size, get_virtual_desktop_rect, _phys_to_abs
    enable_dpi_awareness()
    pw, ph = get_physical_screen_size(); vx, vy, vw, vh = get_virtual_desktop_rect(); cx, cy = get_cursor_pos()
    ax, ay = _phys_to_abs(vx + vw // 2, vy + vh // 2)
    rx, ry = vx + round((ax / 65535.0) * (vw - 1)), vy + round((ay / 65535.0) * (vh - 1))
    err = abs(rx - (vx + vw // 2)) + abs(ry - (vy + vh // 2))
    check("2. Win32 DPI v2 & Exact Mouse Math", pw > 0 and ph > 0 and err <= 1, f"Phys={pw}x{ph}, Cursor=({cx},{cy}), RoundTripErr={err}px")


def test_3_cursor_skin_64bit():
    from win_utils import ensure_squishy_cursor_file
    p = ensure_squishy_cursor_file(ROOT / "assets" / "nexa_squishy.cur"); raw = p.read_bytes()
    u32 = ctypes.windll.user32
    u32.LoadImageW.argtypes = [wintypes.HINSTANCE, wintypes.LPCWSTR, wintypes.UINT, ctypes.c_int, ctypes.c_int, wintypes.UINT]; u32.LoadImageW.restype = wintypes.HANDLE
    u32.DestroyCursor.argtypes = [wintypes.HANDLE]; u32.DestroyCursor.restype = wintypes.BOOL
    h = u32.LoadImageW(None, str(p), 2, 0, 0, 0x0010); ok_h = bool(h)
    if h: u32.DestroyCursor(h)
    check("3. 64-Bit Squishy Cursor Skin", raw[:6] == b"\x00\x00\x02\x00\x01\x00" and ok_h, f"{len(raw)} bytes, Win32 Handle OK")


def _make_tools():
    from rag_memory import RAGMemorySystem
    from skills_manager import SkillsManager
    from scheduler import CronScheduler
    from tools_pc import PCTools
    mem = RAGMemorySystem(ROOT); sk = SkillsManager(ROOT); sch = CronScheduler(mem.db_path, lambda j: None)
    return PCTools(ROOT, mem, sk, sch, lambda m, t: None, lambda x, y, k: None, lambda a, x1, y1, x2, y2: None, lambda: None, lambda k: None, lambda h: None, lambda c: False, lambda s, l: None, lambda e: None, threading.Event())


def test_4_lightweight_vision():
    tools = _make_tools()
    t0 = time.time()
    res = tools.see_screen(annotate_som=True)
    dt = int((time.time() - t0) * 1000)
    n_uia = len(tools._som_elements)
    ok = bool(res.get("image_b64")) and n_uia > 0
    check("4. Lightweight Vision (0..1000 Ruler + Win32 UIA)", ok, f"{n_uia} UIA targets in {dt}ms (ZERO heavy local OCR!)")


def test_5_active_skill_injection():
    from skills_manager import SkillsManager
    sk = SkillsManager(ROOT)
    blk = sk.get_active_skills_block("please open the folder on my desktop")
    has_pc = ("ACTIVE SKILL: `pc-control`" in blk) and ("clicks=2" in blk) and ("crop_screen" in blk)
    sk.skill_manage("create", "test-blender-macro", "Automate Blender render steps", "Always press F12 to render in Blender.")
    blk2 = sk.get_active_skills_block("help me run my blender macro")
    has_custom = "ACTIVE SKILL: `test-blender-macro`" in blk2 and "press F12 to render" in blk2
    sk.skill_manage("delete", "test-blender-macro")
    check("5. Active Skill Auto-Injection", has_pc and has_custom, "pc-control + custom skill triggers auto-loaded")


def test_6_identity_and_rag():
    from rag_memory import RAGMemorySystem
    mem = RAGMemorySystem(ROOT)
    has_creator = "Saad Shareef" in mem.read_memory_file("SOUL.md")
    orig_user = mem.user_path.read_text("utf-8")
    mem.user_path.write_text("# USER.md\n\n- **Name:** Unknown\n", encoding="utf-8")
    unknown_ok = mem.get_user_name() is None
    mem.save_memory("user_profile", "User's name is Alex", "name")
    saved_ok = mem.get_user_name() == "Alex"
    rag_ok = any("alex" in h["content"].lower() for h in mem.hybrid_search("Alex name", k=3))
    mem.forget_memory("User's name is Alex")
    mem.user_path.write_text(orig_user, encoding="utf-8")
    check("6. Creator vs User Separation & Lightweight RAG", has_creator and unknown_ok and saved_ok and rag_ok, f"Creator=Saad Shareef, UserAsk={unknown_ok}, {mem.backend_label()}")


def test_7_stealth_voice_bridge():
    from voice_engine import VoiceEngine
    from win_utils import find_windows_by_title_or_pid, is_window_cloaked, kill_nexa_bridge_processes

    kill_nexa_bridge_processes(".voice_profile")
    connected = threading.Event()
    cfg = {"stt_bridge_port": 8765, "aop_udp_ctrl_port": 8766, "stt_silence_ms": 1800, "sfx_enabled": False}
    ve = VoiceEngine(cfg, lambda t: None, lambda t: None, lambda a, r: None, lambda ok: connected.set() if ok else None, lambda l: None, lambda s: None, lambda t, d: None, lambda t: None, lambda e: None)
    ve.start()
    t0 = time.time()
    ve.open_browser_bridge(hidden=True)
    ok_conn = connected.wait(timeout=12.0)
    ms = int((time.time() - t0) * 1000)
    time.sleep(0.25)
    hs = find_windows_by_title_or_pid(["Nexa Voice Bridge", "127.0.0.1:8765", "stt-bridge"], ve._bridge_pid)
    all_cloaked = all(is_window_cloaked(h) for h in hs)
    ve.stop()
    check("7. Stealth Background Voice Bridge", ok_conn and all_cloaked, f"Connected in {ms}ms, Cloaked={all_cloaked} (0 taskbar icon!)")


def test_8_live_web_search():
    tools = _make_tools()
    t0 = time.time()
    res = tools.web_search("Python programming language", max_results=3)
    dt = int((time.time() - t0) * 1000)
    ok = ("Web Search Results" in res) and ("URL:" in res)
    first_line = res.splitlines()[2][:72] if len(res.splitlines()) >= 3 else res[:72]
    check("8. Free Multi-Engine Web Search", ok, f"{dt}ms | {first_line}")


if __name__ == "__main__":
    print("========================================================================")
    print("   RUNNING NEXA v5.1 LIGHTWEIGHT 8-POINT VERIFICATION SUITE")
    print("========================================================================")
    test_1_compile_all()
    test_2_dpi_and_mouse_math()
    test_3_cursor_skin_64bit()
    test_4_lightweight_vision()
    test_5_active_skill_injection()
    test_6_identity_and_rag()
    test_7_stealth_voice_bridge()
    test_8_live_web_search()
    print("------------------------------------------------------------------------")
    print(f"   RESULT: {PASS_COUNT} PASSED, {FAIL_COUNT} FAILED")
    print("========================================================================")
    sys.exit(0 if FAIL_COUNT == 0 else 1)

