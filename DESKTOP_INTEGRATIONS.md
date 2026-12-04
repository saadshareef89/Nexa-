# Nexa desktop V1

Run `dist/setup.exe` on 64-bit Windows. Choose a writable installation folder. The setup program and Nexa use the Windows GUI subsystem. Nexa lives in the tray and shows its slime on the desktop. Click the slime or choose **Open Nexa Panel** to open chat history. Images appear beside the slime and retract after about eight seconds. Pin an image to keep it open.

## Task views

| Say or type | Result |
|---|---|
| Plan a trip from Mumbai to Pune for 2 days | A locally saved day plan, interactive road map, duration, distance and public directions link. Use the returned trip ID to reopen it or change a day note. |
| Tell me the news about space | A searchable briefing with linked articles and dates. The map highlights country names found in the headlines and excerpts. |
| Show the globe over Pune | A rotatable globe with a marker at the geocoded location. |
| Show recent earthquakes | A globe and a USGS event list with magnitude, time and depth for up to 100 events from the past day. |
| Weather in Pune | An Open-Meteo forecast with daily temperatures and rain probability. |

The five desktop views use local HTML, bundled map libraries and your default browser. General AI conversation and complex tool requests use the NVIDIA key set in Nexa. The example requests above have a direct path. Live routing, geocoding, articles, online map tiles and forecasts use public internet services. The globe's base geography is bundled. Nexa reports missing road geometry when the routing service cannot supply a route.

Itineraries live in `NexaWorkspace/Trips`. Generated views are snapshots in `NexaWorkspace/Views`. Request a new forecast or briefing to refresh the data. The install payload excludes credentials, personal chats, voice profiles and workspace contents. Setup preserves existing settings and saves earlier versions of changed bundled skills under `NexaWorkspace/Skill backups`.

## Automation and voice

Say **Enter automation mode** or select **Automation mode** from the tray. Nexa moves to the center, displays its status and listens for the task. You can also give the task in the same sentence. Press **F2** to release physical input immediately. The guard also releases on completion, cancellation or after two minutes. F12 remains available as a backup.

Automation mode loads its dedicated skill on the task turn. It supports opening a URL, finding, focusing, waiting for and arranging windows, working with workspace documents, timers, search and the five project tools. The mode has a bounded tool list. Telegram sessions have their own queue, cancellation and history.

The wake word uses bundled Sherpa models. With an NVIDIA key and One-Breath off, desktop commands use NVIDIA speech recognition. Browser recognition handles One-Breath and fallback. Edge TTS streams spoken replies. Install the app in a writable location so it can save settings and chat history.

## Telegram

Choose **Set up Telegram** in Nexa's tray menu. Enter the BotFather token and your numeric user ID, restart Nexa, then open the bot's private chat. The bot registers its native command menu with Telegram. `/help` and the menu use the same list. Only the configured owner's private chat is accepted. Plain trip, forecast and news requests return text and public links on the phone.

## Building and checking

From the project root on Windows with Python 3.12, install `requirements.txt` and PyInstaller into the project virtual environment. Run these commands in PowerShell.

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s src -p 'test*.py'
.\.venv\Scripts\python.exe installer/build_release.py
```

The build stages a new application under `build/release`, constructs an explicit release payload and creates `dist/setup.exe`. It installs that payload into a temporary directory and runs the installed application's offline self-test. The original five source checkouts remain in `Github_projects`. Existing TREK server records can still be opened from a development installation with that service configured.

The V1 task designs draw from [TREK](https://github.com/liketrek/TREK), [CesiumJS](https://cesium.com/platform/cesiumjs/), [God's Eye View](https://github.com/bilawalsidhu/gods-eye-view), [World Monitor](https://github.com/koala73/worldmonitor) and [Atmos](https://github.com/Crusty-chirayu/Atmos). Leaflet and D3 licenses are bundled under `assets/task_views`. Globe coastlines and the region map use Natural Earth geography.
