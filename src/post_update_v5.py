"""Nexa v5.0 Post-Update Initializer + 64-bit Win32 Cursor & BM25 Auto-Hardener."""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))


def apply_safety_patches():
    # 1. Harden 64-bit HANDLE argtypes on LoadImageW & DestroyCursor in src/win_utils.py
    wu = ROOT / "src" / "win_utils.py"
    if wu.exists():
        s = wu.read_text("utf-8")
        old_sig = "u32.LoadImageW.restype = wintypes.HANDLE"
        new_sig = (
            "u32.LoadImageW.argtypes = [wintypes.HINSTANCE, wintypes.LPCWSTR, wintypes.UINT, ctypes.c_int, ctypes.c_int, wintypes.UINT]\n"
            "        u32.LoadImageW.restype = wintypes.HANDLE\n"
            "        u32.DestroyCursor.argtypes = [wintypes.HANDLE]; u32.DestroyCursor.restype = wintypes.BOOL"
        )
        if "DestroyCursor.argtypes" not in s and old_sig in s:
            wu.write_text(s.replace(old_sig, new_sig, 1), encoding="utf-8")

    # 2. Fix SQLite FTS5 BM25 score polarity (more negative = stronger match!) & chat_fts cleanup in src/rag_memory.py
    rm = ROOT / "src" / "rag_memory.py"
    if rm.exists():
        s = rm.read_text("utf-8")
        s = s.replace(
            "bm25_scores[int(rid)] = 1.0 / (1.0 + max(0.0, -float(rank)))",
            "bm25_scores[int(rid)] = min(1.0, abs(float(rank)) / (abs(float(rank)) + 1.0))",
        )
        old_del = 'c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,))'
        new_del = 'c.execute("DELETE FROM chat_fts WHERE chat_id = ?", (chat_id,))\n            c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,))'
        if "DELETE FROM chat_fts" not in s and old_del in s:
            s = s.replace(old_del, new_del, 1)
        rm.write_text(s, encoding="utf-8")


def main():
    apply_safety_patches()

    from rag_memory import RAGMemorySystem
    from skills_manager import SkillsManager
    from win_utils import ensure_squishy_cursor_file

    # 1. Update config.json safely
    cfg_p = ROOT / "config.json"
    cfg = json.loads(cfg_p.read_text("utf-8")) if cfg_p.exists() else {}
    cfg.setdefault("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")
    cfg.setdefault("base_url", "")
    cfg["max_context_tokens"] = 1000000
    cfg["max_output_tokens"] = 32768
    cfg.setdefault("fast_mode", True)
    cfg["max_agent_steps"] = 16
    cfg.setdefault("stt_silence_ms", 1800)
    cfg.setdefault("one_breath_mode", False)
    cfg["wake_sensitivity"] = float(cfg.get("wake_sensitivity", 0.72))
    cfg.setdefault("slime_scale", 1.0)
    cfg.setdefault("sfx_enabled", True)
    cfg["auto_open_tables"] = True
    cfg["tts_voice"] = "en-US-AvaNeural"
    cfg["tts_rate"] = "+6%"
    cfg["tts_pitch"] = "+5Hz"
    cfg_p.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
    print("      [OK] config.json upgraded to v5.0")

    # 2. Generate supersampled cute squishy mochi hardware cursor (.cur)
    cur_path = ensure_squishy_cursor_file(ROOT / "assets" / "nexa_squishy.cur")
    print(f"      [OK] Generated cute squishy mochi AI cursor: {cur_path.name}")

    # 3. Seed Memory files (SOUL.md, USER.md, MEMORY.md, daily/) & SQLite RAG DB
    mem = RAGMemorySystem(ROOT)
    print(f"      [OK] Local Vector RAG Memory ready ({mem.backend_label()})")

    # 4. Seed built-in Hermes-style starter skills
    sk = SkillsManager(ROOT)
    print(f"      [OK] Skills System ready ({len(sk.list_skills())} starter skills installed)")

    # 5. Rebuild Far-Field 70-80% Fuzzy "Hey Nexa" BPE grammar (14 calibrated variants!)
    bpe = ROOT / "models" / "kws" / "bpe.model"
    if bpe.exists():
        import sentencepiece as spm
        sp = spm.SentencePieceProcessor(model_file=str(bpe))
        phrases = [
            ("HEY NEXA", 2.9, 0.14), ("HEY NEKSA", 2.9, 0.14), ("HEY NECKSA", 2.8, 0.15),
            ("HEY NEXSA", 2.8, 0.15), ("HEY NESSA", 2.6, 0.17), ("HEY NIXA", 2.6, 0.17),
            ("HEY NAXA", 2.6, 0.17), ("HEY NEXTA", 2.5, 0.18), ("HEY NESA", 2.6, 0.17),
            ("HEY NEX", 2.4, 0.20), ("HEY NEKS", 2.4, 0.20), ("HEY NECKS", 2.3, 0.21),
            ("AY NEXA", 2.5, 0.18), ("EY NEXA", 2.5, 0.18),
        ]
        lines = [" ".join(sp.encode(p, out_type=str)) + f" :{b} #{t} @HEY_NEXA" for p, b, t in phrases]
        (ROOT / "models" / "keywords.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"      [OK] Far-field 70-80% fuzzy 'Hey Nexa' grammar built ({len(lines)} variants)")

    print("\n========================================================================")
    print("   NEXA v5.0 READY! Developed by Saad Shareef")
    print("   Hotkeys: Ctrl+Alt+Space (Talk) | Alt+S (Snip) | Alt+H (Hide) | F12 (Stop)")
    print("========================================================================")


if __name__ == "__main__":
    main()

