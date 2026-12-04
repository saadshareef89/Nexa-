---
name: native-projects
description: Open and navigate the bundled TREK, Cesium, God's Eye View, World Monitor and Atmos projects.
triggers: [trek, cesium, casium, god's eye view, gods eye view, world monitor, atmos, atoms, 3d globe, forecast]
---

Match the requested task to the original project. For a named location, pass it to the project tool and use the resolved coordinates. Ask for a more specific location when there are multiple plausible matches.

- **TREK**. Use `plan_trip` with origin, destination, and any dates or day count. Use `trek_tools` and `trek_action` to inspect or edit the saved trip through TREK's MCP server. Report if the road provider could not return geometry.
- **Cesium**. Use `open_original_project` with module `geography`. For a follow-up about what is visible, inspect the actual Cesium window with `see_screen`. Distinguish the geocoded place from what the renderer displays.
- **God's Eye View**. Use module `earth`. Send the named place to the interface's camera. Use `earth_mcp_catalog` to check what the local project's MCP server exposes. Report any provider error shown by the app.
- **World Monitor**. Use `world_monitor_news` with the topic or country code. Check headline dates and source links. Report feed availability separately from map rendering.
- **Atmos**. Use `place_forecast` for a named city or `atmos_forecast` for coordinates. Use the forecast's local date and label the returned units.

Confirm that the tool opened the intended original interface before reporting that it opened. Identify any unavailable map layer, feed, or model by name.
