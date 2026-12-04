# Nexa V1 changes and final QA

## Current status

The earlier Windows build is at `dist/setup.exe`. Use the source run to test the current QA changes. The earlier installer does not contain them.

The current source adds a response-style selector, recognizes more automation entry phrases, restores the slime’s previous position and dock state on exit, and sends consistent Windows wheel events. The wake listener applies the selected sensitivity to each keyword, keeps the microphone waveform intact for its primary detector, and holds a steady gain per utterance for its far-field detector. Desktop project requests now route to the original checkouts. A fresh installation and all five original dashboards still need end-to-end verification.

## QA evidence from this pass

- A Python Qt test submitted “Hey Nexa, could you switch to automation mode, please?” It verified that the overlay appeared, the slime centered to within one pixel, listening started, and the prior position and dock were restored on exit. The same test verified that Professional was saved and applied to the model prompt. The test used a simulated input guard. Windows computer use could not locate the preview window, so the physical F2 check is still open.
- The first replay through the previous wake listener failed even at full fixture volume. The updated audio callback and detector loop recognized “Hey Nexa” once each at 100%, 10%, and 3% fixture gain, at 1,190 ms, 1,050 ms, and 1,090 ms into the audio. Silence produced zero wake events. A separate check received the actual local UDP wake notification. The replay used a simulated device and the timestamps include the spoken phrase. Physical microphone sensitivity and wake-to-caption latency remain open.
- The latest full Python regression run passed 30 tests. It included automation scrolling, native MCP response handling, forecast date selection, native dashboard URLs, expired TREK session recovery, browser cancellation, the PC Bridge round trip, and the existing desktop and Telegram regressions.
- The original TREK returned HTTP 200 from its readiness endpoint after a long startup. Its MCP check timed out. The new frontend compiled with the bundled offline basemap. A running-server probe timed out, so the map still needs browser verification. World Monitor served its original dashboard HTML with HTTP 200 after a long startup. Headless Edge remained on the loading screen in one test and timed out loading the page on retry. Some native feeds reported unavailable Redis seed data.
- World Monitor now reuses a single router initialization when its dashboard starts many requests together. Nexa targets the original `/dashboard` page and serves the compiled dashboard when it is available, with the original API handlers and embed policy attached on loopback. A loopback test passed for the original RSS handler and embed permissions. Vite emitted the production dashboard and its assets. Browser map rendering and live feeds still need verification. [Vite preview middleware](https://vite.dev/guide/api-plugin.html#configurepreviewserver)
- Nexa no longer generates the replacement HTML dashboards. The Cesium integration uses the bundled Natural Earth imagery as its base. For street tiles, record the exact provider or error if the problem recurs. [OpenStreetMap tile requirements](https://operations.osmfoundation.org/policies/tiles/)
- The Atmos, God’s Eye View and Cesium dependency installs finished. God’s Eye View’s production page returned HTTP 200 and its native MCP endpoint listed 30 tools. Cesium produced its renderer bundle. Its original server now binds the IPv4 loopback address used by Nexa and serves the viewer and renderer without starting the Sandcastle mirror. The viewer page returned HTTP 200 after that fix. Atmos and World Monitor reached their development-server listeners after long cold starts. Nexa starts prebuilt Atmos and God’s Eye View when those builds are available. The checkout path can be configured with `NEXA_PROJECTS_PATH`.
- Headless Edge rendered the Cesium 1.147.0 canvas and the Hyderabad marker while external requests were blocked. The bundled Natural Earth base layer reported ready. Street-level imagery remains a separate live check.
- God’s Eye View now uses its own `show_in_gods_eye_view` MCP tool for navigation. The live test command for Hyderabad produced a loopback camera link at 17.384°, 78.456°. The native `get_earthquakes` tool also returned live events. The browser camera arrival still needs verification.
- Nexa starts the optional PC Bridge without blocking the desktop event loop and shows a bind failure in Settings. The two PC Bridge regression tests passed after this fix.
- The tray’s **Locate original projects…** command checks that the selected `Github_projects` directory contains every original checkout. It saves the path to Nexa’s local configuration for the next launch.
- The Atmos production build found two route-handler type errors. Nexa’s checkout now keeps the redirect validator in the auth library and gives the alert GET handler a valid route signature. The production build generated all 22 static pages. The original dashboard returned HTTP 200 and the native weather API returned a forecast for Hyderabad. Browser rendering and the spoken answer still need an end-to-end check.
- Fresh TREK databases start with MCP disabled. Nexa now enables TREK’s built-in MCP add-on for its loopback SQLite server. TREK still checks the local session. Nexa also refreshes an expired local session once when TREK reports unauthorized through the MCP client. The rebuilt server still needs a native tool and itinerary test.
- TREK now stages a clean server build and publishes it after TypeScript emits the entry point. A controlled compiler failure preserved the previous server output. A successful retry replaced it. The real server rebuild is running with the same larger Node heap used by Nexa’s dependency installer.
- The Windows package now declares the IANA timezone data dependency. The development Windows environment now resolves Asia/Kolkata. The installer’s frozen-app smoke test checks that zone before exercising the desktop. [Python timezone data sources](https://docs.python.org/3/library/zoneinfo.html#data-sources)
- The installer build stages the new executable and replaces `dist/setup.exe` after its clean-install self-test succeeds. PyInstaller reported a child-process timeout during the new build. The existing installer and app binaries both declare the Windows GUI subsystem. The latest setup candidate has yet to pass its installation smoke test.
- F2 also cancels a pending dashboard request before it opens a browser window. A service that has already started can finish warming up for the next request.

## Set up the test

1. Quit any running Nexa instance from the tray. From the source workspace run `install_dependencies.bat` for the original projects. It requires Node 24.15 or newer within the 24.x series. First startup can take longer while an original dashboard compiles. Service logs are under `NexaWorkspace/.services`.
2. Run `start.bat` from the project root. Check that the slime and tray icon appear. Text commands can be entered by clicking the slime to open the panel. The source launcher intentionally runs in a console. Test the no-console requirement separately with the Windows installer.
3. Set the NVIDIA key in Nexa for model and NVIDIA speech tests. For the optional Telegram test, use the tray entry **Set up Telegram** and restart Nexa.
4. In an updated installed copy, use **Locate original projects…** in the tray to select the prepared `Github_projects` folder, then restart Nexa. The active development checkout already uses that folder by default.

## Test the Windows build one update at a time

### Photo and panel

Close the panel. Ask by voice, “Show me a photo of a red panda.” Watch Nexa for at least ten seconds.

**Expected result**. In the earlier build, the photo should appear by the slime and retract after about eight seconds unless pinned. The panel should stay closed.

### Captions and speech

With the panel closed, ask a short question. Interrupt the spoken reply, then ask another question.

**Expected result**. Captions should appear by the slime. The next reply should start with its first words. The earlier release fixed a playback queue race and tested speech with a generated fixture.

### Speech-to-text

Open the panel only if you need to inspect the transcript. Say “What is the weather in Hyderabad?” at normal volume and then softly. Compare the visible final transcript to what you said.

**Expected result**. The listening cue appears after wake, the transcript includes the city, and Nexa dispatches the resulting question once. Record the configured speech provider and any latency or dropped words.

### Quiet wake word

Put the mic at its usual position. Say “Hey Nexa” ten times in a normal speaking voice, then ten times quietly. Record how many times the listening caption appears. In a screen recording, measure from the end of “Nexa” to the first visible listening cue. Leave the room quiet for two minutes and count false wakes.

**Expected result**. Quiet wake detection and latency still need measurements on your mic. Keep wake-to-cue time separate from the time to transcribe and answer a request.

### Automation entry

Try **Automation mode** from the tray, then try “Enter automation mode” by voice. Repeat with “Go into automation mode” and “Switch to automation mode.” For each attempt, verify the center position and overlay before giving the task.

**Expected result**. The current matcher accepts all three phrases locally. The slime should center over the visible overlay and wait for a spoken task.

### Automation task and stop

With the overlay visible, ask “Draft a thank-you note in NexaWorkspace.” Check that the file is written and the overlay clears. Enter again, then press F2 while it waits.

**Expected result**. F2 should immediately release the keyboard and mouse and dismiss the overlay. Physical-key behavior on your PC remains unverified.

### Desktop scrolling

Open a long local document in a Windows app. Ask Nexa to scroll its document pane down a little, then up a little. Repeat in a two-pane window with the pointer initially over the other pane. Try the same request in automation mode.

**Expected result**. Only the intended pane should move. The current source accepts a direction and a number of wheel notches inside and outside automation mode.

### Telegram

In the configured private bot chat, open Telegram’s command menu and send `/help`. Compare the commands. Send `/voice off`, ask for the weather, and check that the reply is text.

**Expected result**. The menu and help should list the same commands. The earlier release verified registration with simulated API calls. A live bot exchange remains unverified.

### Personality modes

In Nexa Settings, choose **Response style**. Select Normal, Sweet, and Professional in turn and ask the same neutral question. Restart Nexa with Professional selected.

**Expected result**. The next reply should follow the selected style. Professional should remain selected after restart.

### Skill routing

Enter automation mode and ask for a small, reversible desktop task. Then ask Nexa to use the installed **native-projects** skill and describe the five native dashboards. Ask for one of the dashboards from the table below.

**Expected result**. The automation skill is loaded for the follow-up task. The project request follows the native integration and opens the original view.

## Test the original projects when integrated

The earlier installer uses simplified task views. The current source routes the examples below to the original projects, including the existing TREK MCP client. Run these checks against the current source. Each pass requires the original view to render and respond.

### TREK

“Plan a two-day road trip from Mumbai to Pune in TREK.” In its shared map, switch to **Offline basemap** and back to **Street basemap**.

**Expected result**. The original TREK opens a saved itinerary with a road line and stops. The offline base shows country outlines and keeps the same itinerary and route. The street base adds detail when its provider is available. An edit is visible when the trip is reopened.

### God's Eye View

“Open God’s Eye View and navigate to Hyderabad, India.”

**Expected result**. The original dashboard opens and its camera moves to Hyderabad. The layer controls and scene respond in that dashboard. Report exactly what loads if a provider needs credentials.

### Cesium

“Open Cesium and show Hyderabad in 3D.”

**Expected result**. The original Cesium renderer opens, the camera gets to Hyderabad, and the scene supports pan, zoom and rotation. Test one follow-up about the visible scene and compare the response with the rendered view.

### World Monitor

“Open World Monitor and show the latest news for India.”

**Expected result**. The original dashboard opens in the requested region. Verify map rendering, headline timestamps, clickable sources and an applicable filter.

### Atmos

“Open Atmos and show tomorrow’s forecast for Hyderabad.”

**Expected result**. The original Atmos dashboard opens at Hyderabad. The spoken and written forecast uses tomorrow’s local date with Celsius highs and lows. Check the map or weather layer in Atmos separately.

Record the page or dashboard name and, if the map is blocked, the exact message and provider shown. A text answer, screenshot, or empty map shell does not establish that an integration works.

## Run the repeatable checks

Run these commands in PowerShell from the project root.

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s src -p 'test*.py'
Start-Process -FilePath .\dist\setup.exe -ArgumentList '--verify-payload' -Wait -PassThru
```

Check each original project separately. This makes startup failures easier to isolate.

```powershell
.\.venv\Scripts\python.exe src\project_services.py --check travel
.\.venv\Scripts\python.exe src\project_services.py --check geography
.\.venv\Scripts\python.exe src\project_services.py --check earth
.\.venv\Scripts\python.exe src\project_services.py --check news
.\.venv\Scripts\python.exe src\project_services.py --check weather
```

Each check requests the native page or health endpoint. TREK and God’s Eye View also report the number of tools returned by their native MCP servers. Use the manual checks above to verify that the actual map renders, navigation arrives at the right place, and the feeds load.

The installer check extracts to a temporary directory. An exit code of `0` confirms that the packaged application passes its offline smoke test. Use the tables above for visual behavior, live services, and the microphone and keyboard on your Windows PC.

## Clean Windows installation

1. Use the updated `setup.exe` only after this guide records a passing staged build. Select a fresh install folder so your current Nexa settings and data remain available.
2. Launch Nexa from its shortcut. Check the tray, slime, captions, and native dashboard launch. Look for unexpected Command Prompt windows during install, startup, and dashboard launch.
3. Locate the prepared original checkouts from the tray, restart Nexa, and repeat the five integration checks. The current packaging requires the original checkout folder and Node.js on the installed machine.
