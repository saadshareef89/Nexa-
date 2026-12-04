"""Nexa v5.1 Migration Script: separates Creator (Saad Shareef) vs Unknown User, refreshes core skills & panel label."""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))

from rag_memory import DEFAULT_SOUL, DEFAULT_USER, RAGMemorySystem
from skills_manager import SkillsManager
from win_utils import ensure_squishy_cursor_file


def main():
    # 1. Update panel sender label from hardcoded 'Saad' -> 'You'
    panel_p = ROOT / "src" / "ui_panel.py"
    if panel_p.exists():
        txt = panel_p.read_text("utf-8")
        if '<div class="sender">Saad</div>' in txt:
            panel_p.write_text(txt.replace('<div class="sender">Saad</div>', '<div class="sender">You</div>'), encoding="utf-8")
            print("      [OK] Updated ChatPanel user sender label to 'You'")

    # 2. Refresh SOUL.md (Creator: Saad Shareef) & migrate default USER.md -> Unknown if it was auto-seeded
    mem = RAGMemorySystem(ROOT)
    mem.soul_path.write_text(DEFAULT_SOUL, encoding="utf-8")
    cur_user = mem.user_path.read_text("utf-8", errors="ignore") if mem.user_path.exists() else ""
    if "Likes cute squishy minimal visuals" in cur_user or not cur_user.strip():
        mem.user_path.write_text(DEFAULT_USER, encoding="utf-8")
        print("      [OK] Reset auto-seeded USER.md -> Name: Unknown (Creator Saad Shareef kept in SOUL.md)")
    else:
        print(f"      [OK] Preserved existing USER.md (detected name: {mem.get_user_name() or 'Unknown'})")

    # 3. Force-upgrade core skills (pc-control v2.0 + memory-ops v2.0) while preserving all custom user skills!
    sk = SkillsManager(ROOT)
    sk._seed_starters(force_core=True)
    print(f"      [OK] Core skills upgraded ({len(sk.list_skills())} total skills ready)")

    # 4. Verify squishy hardware cursor asset
    cur = ensure_squishy_cursor_file(ROOT / "assets" / "nexa_squishy.cur")
    print(f"      [OK] Squishy hardware cursor verified: {cur.name}")


if __name__ == "__main__":
    main()

