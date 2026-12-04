---
name: world-monitor-news
description: Research public headlines and explain regional or topical developments using the local World Monitor briefing.
triggers: [news, latest news, today's news, world news, what's happening, headlines, breaking news, world monitor, worldometer]
version: 2.2
---

# World news

Call world_monitor_news with a country or topic, and pass limit when the user asks for more (up to 20 results). Nexa's NVIDIA model should summarize the evidence and keep the full list of relevant publisher links in the written answer. On desktop, the original World Monitor dashboard opens alongside the written summary. Verify its map and filters separately from the headlines returned for chat. Cite DuckDuckGo News or Google News RSS as the retrieval service and each article's publisher as the source.

Use world_brief for a country briefing from public headlines. Say which dataset is unavailable and use a source that can actually answer the question. Keep publication dates distinct from event dates and avoid inferring market values or live positions from headlines.
