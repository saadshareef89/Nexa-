> Mobile update, 30 November 2026: NexaMobile now contains the 2.0 implementation, including real ARM Needle inference, Sherpa wake models, voice fixes, a squishy overlay and AI controls. See NexaMobile/README.md and NexaMobile/BUILD_REPORT.md. The original static review below describes the earlier snapshot; its Android findings may have been addressed by this update. Desktop code was not upgraded in this task.

# Nexa project review

Nexa is a Windows AI desktop companion with an Android companion app. It combines a floating Qt interface, speech, NVIDIA Nemotron, PC control, memory, reminders, and skills. Android adds phone tools and can send commands to the PC.

## Project map

| Path | Purpose |
| --- | --- |
| `src/nexa_app.py` | Windows entry point and coordinator. |
| `src/brain_nemotron.py` | AI requests, prompts, streaming, tool loop. |
| `src/tools_pc.py`, `src/win_utils.py`, `src/win_ocr.py` | PC control, workspace, web, capture and OCR. |
| `src/voice_engine.py`, `src/web_stt_bridge.html`, `src/nexa_aop_daemon.py` | Speech recognition bridge, TTS and wake phrase. |
| `src/ui_*.py` | Floating UI, chat panel and visual widgets. |
| `src/rag_memory.py`, `src/scheduler.py` | SQLite memory, chats and reminders. |
| `src/skills_manager.py`, `src/subagents.py`, `skills/` | Skills and parallel workers. |
| `src/pc_bridge.py` | WebSocket PC gateway and optional Cloudflare tunnel. |
| `NexaMobile/` | Kotlin/Compose Android app. |
| `NexaWorkspace/` | Assistant managed files and examples. |
| `memory/`, `nexa_memory.db` | Private local runtime data. |
| `models/kws/`, `assets/` | Wake models and artwork. |
| `installer/`, `Nexa.spec`, `Nexa_V1_Setup.spec` | Packaging. |

## How it works

On Windows, `start.bat` launches `src/nexa_app.py` from `.venv`. It reads `config.json` and `.env`, creates the Qt interface, and starts memory, skills, tools, AI, voice, reminders and the optional PC bridge. Typed or spoken requests reach `NemotronBrain`; it can call `PCTools` to inspect or operate Windows, use the web, edit workspace files, remember information and set reminders. Results appear in the panel or floating widgets and may be spoken through Edge TTS. The wake daemon uses Sherpa ONNX models. Speech recognition uses a browser bridge.

`RAGMemorySystem` stores chats and notes in SQLite and searches with full text plus local n-gram vectors. `CronScheduler` handles reminders. The WebSocket bridge forwards mobile commands to the PC handler and returns results.

On Android, `MainActivity` supplies Compose screens; `NexaBus` shares state, `NexaSettingsStore` persists settings, and foreground services support voice and the floating overlay. `HybridBrain` tries NVIDIA NIM first and then `NeedleEngine`. `ToolRegistry` and `DeviceTools` implement phone actions. `CloudflareBridgeClient` talks to the PC. The build targets SDK 34, minimum SDK 26, and Java 17.

## Setup and verification

`setup.bat` creates a Python environment, installs `requirements.txt`, downloads wake models and configures an NVIDIA key. **It also extracts an embedded source snapshot over existing project files**, so review or back up edits before rerunning it. `start.bat` launches Windows Nexa. Open `NexaMobile` in Android Studio to build Android; no Gradle wrapper was found in the visible tree.

Existing checks include `src/test_pc_bridge.py` and `src/test_fix5_suite.py`. This review was static: I did not launch either app, build Android, call external AI services or run tests.

## Issues found

| Priority | Finding |
| --- | --- |
| High | The PC bridge defaults to `0.0.0.0` and an empty token. Its `command` path does not require an authenticated `hello` handshake. A reachable client may request PC actions. Bind locally by default and authenticate every actionable message. |
| High | `setup.bat` overwrites source paths from its embedded payload. Separate first install from updates and preserve user edits and data. |
| Medium | `src/pc_bridge.py` imports `websockets`, but `requirements.txt` does not list it directly. Fresh installation may fail. |
| Medium | Android's `CloudflareBridgeClient.kt` sends an empty hello token, so it cannot pair when PC authentication is enabled. |
| Medium | Android native offline inference is unfinished. `needle_jni.cpp` is a stub; no bundled GGUF model or native build configuration was found. The current fallback is deterministic intent routing. |
| Medium | `AndroidManifest.xml` requests sensitive permissions including SMS, contacts, calls, accessibility and microphone, and enables cleartext traffic. Review each permission and request access when needed. |
| Low | Version labels differ among desktop comments, `start.bat`, Android and installer names. |
| Low | Databases, caches, bytecode and build outputs are mixed with source. Add a clear source/artifact boundary if distributing or version controlling this project. |

## Suggested upgrades and features

1. Secure PC/mobile pairing with a per-install secret, authenticated commands, revocation and a pairing UI.
2. Make builds reproducible: pin dependencies, add `websockets`, include a Gradle wrapper and document build commands.
3. Replace the embedded setup payload with a safer update process and backups for settings and memory.
4. Show clearly whether Android used cloud AI, a real local model or rule based routing.
5. Add a permission dashboard and confirmation for consequential PC and phone actions.
6. Extend tests for bridge authentication, setup preservation, pairing and key tool flows.
7. Add export, deletion and retention controls for chats, notes and cached images.

This document is based on source inspection on 30 November 2026. Existing implementation files were left untouched.
