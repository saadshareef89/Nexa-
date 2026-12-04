---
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
