import json
import re

from project_services import earth_mcp, earth_tool, project_view, weather_at
import task_views as views


def schema(name, description, properties, required):
    return {"type":"function","function":{"name":name,"description":description,
            "parameters":{"type":"object","properties":properties,"required":required}}}


SCHEMAS = [
    schema("open_map_project", "Open the original TREK, Cesium, God’s Eye View, World Monitor or Atmos interface. Coordinates select the location.",
           {"module":{"enum":["travel","geography","earth","news","weather"],"type":"string"},
            "latitude":{"type":"number"},"longitude":{"type":"number"},"altitude":{"type":"number"},"layer":{"type":"string","enum":["earthquakes","flights","ships","satellites","wildfires"]},"route":{"type":"array","description":"Verified road geometry in order, each point [longitude,latitude].","items":{"type":"array","items":{"type":"number"}}},"trip_id":{"type":"string"},"share_token":{"type":"string"}},["module"]),
    schema("recent_earthquakes","Read timestamped USGS events through the God's Eye earthquake source.",{},[]),
    schema("find_place","Resolve a place using the Atmos geocoder before placing markers or requesting a forecast.",{"place":{"type":"string"}},["place"]),
    schema("atmos_forecast","Fetch the Atmos forecast for verified coordinates.",{"latitude":{"type":"number"},"longitude":{"type":"number"},"days":{"type":"integer"}},["latitude","longitude"]),
    schema("plan_trip","Create an itinerary in TREK through its MCP tools and open its original road map. Ask for missing origin or destination. This plans travel without booking it.",
           {"origin":{"type":"string"},"destination":{"type":"string"},"days":{"type":"integer","description":"Trip length in days (1-30). Defaults to 5."},"start_date":{"type":"string","description":"Optional ISO start date YYYY-MM-DD."},"end_date":{"type":"string","description":"Optional ISO end date YYYY-MM-DD."},"currency":{"type":"string","description":"Currency code, e.g. INR, USD. Defaults to INR."}},["origin","destination"]),
    schema("trek_tools","Discover TREK tools and their inputs, optionally filter by name.",{"search":{"type":"string"}},[]),
    schema("trek_action","Execute a discovered TREK itinerary, map, budget or place tool using its exact schema.",
           {"tool":{"type":"string"},"arguments":{"type":"object","additionalProperties":True}},["tool","arguments"]),
    schema("world_monitor_news","Get keyless world headlines with publisher, date and article links. Opens a full local briefing on desktop.",
           {"country":{"type":"string","description":"Optional two-letter country code, e.g. IN or US."},"topic":{"type":"string","description":"Optional keyword or subject."},"limit":{"type":"integer"}},[]),
    schema("world_brief","Get a public news briefing for a two-letter country code.",
           {"country":{"type":"string"}},["country"]),
]
GUIDE = """Use the original project interfaces. Resolve the requested location and use open_original_project for a named project and place. Use plan_trip for travel planning in TREK, which uses its own MCP server. Use place_forecast for native Atmos weather, place_globe for a Cesium view, and world_monitor_news for sources and the World Monitor interface. For globe follow-ups asking what is visible, inspect the actual screen with the vision model. Confirm a tool result before reporting success."""

SCHEMAS.extend([
    schema("open_original_project", "Open an original project and navigate to a named location.",
           {"module":{"type":"string","enum":["travel","geography","earth","news","weather"]},
            "place":{"type":"string"}}, ["module"]),
    schema("earth_mcp_catalog", "List tools exposed by the original God's Eye View MCP server.",
           {}, []),
    schema("saved_trips", "List or read saved Nexa trips, or update a day note.",
           {"action":{"type":"string","enum":["list","read","set_day_note"]},"trip_id":{"type":"string"},
            "day":{"type":"integer"},"note":{"type":"string"}}, ["action"]),
    schema("place_globe", "Open a rotatable geographic globe, optionally centered on a named city.",
           {"place":{"type":"string"}}, []),
    schema("place_forecast", "Show a city forecast, including daily highs, lows and rain probability.",
           {"place":{"type":"string"},"days":{"type":"integer"},"tomorrow":{"type":"boolean"}}, ["place"])
])
NAMES = {s["function"]["name"] for s in SCHEMAS}


def dispatch(name, args, *, open_view=True, cancel=None):
    token = views.CANCEL.set(cancel)
    try:
        views.check_cancelled()
        return _dispatch(name, args, open_view=open_view)
    finally:
        views.CANCEL.reset(token)


def _dispatch(name, args, *, open_view=True):
    if name in ("open_map_project", "open_original_project"):
        if not open_view:
            return "The interactive project opens on the Windows desktop."
        args = dict(args)
        place = args.pop("place", "")
        if place:
            city = resolve_place(place)
            args.update(latitude=city["latitude"], longitude=city["longitude"])
            if args["module"] == "weather":
                args["location_name"] = city["name"]
        views.check_cancelled()
        return project_view(**args)
    if name == "earth_mcp_catalog":
        result = earth_mcp("tools/list")
        return json.dumps([tool["name"] for tool in result.get("tools", [])])
    if name == "recent_earthquakes":
        if not open_view:
            return views.earthquakes()
        summary, data = earth_tool("get_earthquakes", {"limit": 12})
        views.check_cancelled()
        rows = [f"M{row['magnitude']} · {row.get('place') or 'Location unavailable'} · {row.get('time') or 'Time unavailable'}"
                for row in data.get("rows", [])]
        return "\n".join([summary, *rows, project_view("earth", layer="earthquakes")])
    if name == "find_place":
        return json.dumps(resolve_place(args["place"]), ensure_ascii=False)
    if name == "place_globe":
        return _dispatch("open_original_project", dict(module="geography", place=args.get("place")), open_view=open_view)
    if name in ("atmos_forecast", "place_forecast"):
        city = resolve_place(args["place"]) if name == "place_forecast" else args
        tomorrow = bool(args.get("tomorrow"))
        days = max(2, int(args.get("days", 5))) if tomorrow else args.get("days", 5)
        if not open_view:
            result = views.forecast(city["latitude"], city["longitude"], days, place=city.get("name",""))
            if not tomorrow:
                return result
            lines = result.splitlines()
            return "\n".join([lines[0], *(lines[2:3] or ["Tomorrow's forecast is unavailable."])])
        location = {k: city[k] for k in ("latitude","longitude")}
        opened = project_view("weather", **location, location_name=city.get("name"))
        try:
            forecasts = weather_at(**location, days=days).splitlines()
        except Exception as exc:
            return f"{opened}\nAtmos forecast unavailable: {type(exc).__name__}."
        if tomorrow:
            forecasts = forecasts[1:2] or ["Tomorrow's forecast is unavailable."]
        return "\n".join([opened, *forecasts])
    if name == "plan_trip":
        from trek_integration import plan_trip
        return plan_trip(**args, open_view=open_view)
    if name == "saved_trips":
        result = views.trip_action(**args)
        if isinstance(result, dict):
            result = {key: result[key] for key in ("title", "summary", "cards")}
        return json.dumps(result, ensure_ascii=False)
    if name in ("trek_tools","trek_action"):
        from trek_integration import mcp_call, trek_tools
        if name == "trek_action":
            return mcp_call(args["tool"], args["arguments"])
        search = str(args.get("search","")).casefold()
        return json.dumps([t for t in trek_tools() if search in t["name"].casefold()][:20], ensure_ascii=False)
    if name in ("world_monitor_news", "world_brief"):
        return world_monitor_news(args.get("country"), args.get("topic"), args.get("limit",8), open_view=open_view)
    raise ValueError("Unknown project tool")


def _keyless_news(query, limit):
    try:
        from ddgs import DDGS
        hits = DDGS(timeout=5).news(query, backend="duckduckgo", max_results=limit)
        if hits:
            return "DuckDuckGo News", hits
    except Exception:
        pass

    import xml.etree.ElementTree as ET
    import httpx

    response = httpx.get("https://news.google.com/rss/search",
                         params={"q": query, "hl": "en-IN", "gl": "IN", "ceid": "IN:en"}, timeout=7)
    response.raise_for_status()
    hits = [{"title": item.findtext("title"), "source": item.findtext("source"),
             "date": item.findtext("pubDate"), "url": item.findtext("link")}
            for item in ET.fromstring(response.content).findall(".//item")[:limit]]
    return "Google News RSS", hits


def resolve_place(place):
    parts = [part.strip() for part in place.split(",") if part.strip()]
    if not parts:
        raise ValueError("Supply a place name.")
    countries = {"india": "IN", "united states": "US", "united kingdom": "GB",
                 "canada": "CA", "australia": "AU", "pakistan": "PK"}
    if len(parts) == 2 and parts[0].casefold() in countries:
        return views.locate(parts[1], country_code=countries[parts[0].casefold()])
    if len(parts) > 1 and parts[-1].casefold() in countries:
        return views.locate(parts[0], country_code=countries[parts[-1].casefold()])
    return views.locate(parts[0])


_PROJECT_ALIASES = {
    "god's eye view":"earth", "gods eye view":"earth", "god eye view":"earth",
    "cesium":"geography", "casium":"geography", "world monitor":"news",
    "atmos":"weather", "atoms":"weather", "trek":"travel",
}


def direct_request(text):
    query = text.strip().rstrip(".!?").replace("’", "'")
    match = re.fullmatch(r"(?:open|launch) world monitor and show (?:me )?(?:the )?(?:latest )?news (?:for|in|about) (.+)", query, re.I)
    if match:
        region = match[1]
        code = {"india":"IN", "united states":"US", "united kingdom":"GB"}.get(region.casefold())
        return "world_monitor_news", {"country": code} if code else {"topic":region}
    match = re.fullmatch(r"(?:open|launch) (?:atmos|atoms) and show (?:me )?(?:the )?(tomorrow's )?forecast (?:for|in) (.+)", query, re.I)
    if match:
        return "place_forecast", {"place":match[2], "days":2 if match[1] else 5, "tomorrow":bool(match[1])}
    match = re.fullmatch(r"(?:open|launch) (?:cesium|casium) and show (?:me )?(.+) in 3d", query, re.I)
    if match:
        return "open_original_project", {"module":"geography", "place":match[1]}
    projects = "|".join(re.escape(name) for name in _PROJECT_ALIASES)
    match = re.fullmatch(
        rf"(?:please )?(?:open|launch|show)(?: me)? (?:the )?({projects})(?:[, ]+(?:and )?(?:navigate to|go to|center on|over|in) (.+))?",
        query, re.I,
    )
    if match:
        return "open_original_project", {"module":_PROJECT_ALIASES[match[1].casefold()], "place":match[2] or ""}
    return views.direct_request(query)


def world_monitor_news(country=None, topic=None, limit=8, *, open_view=True):
    country = str(country or "").strip()
    country_code = country.upper() if len(country) == 2 else None
    topic = str(topic or "").strip()
    if len(country) == 2:
        # Region-qualified query also helps distinguish IN from the English preposition.
        country = {"IN": "India", "US": "United States", "GB": "United Kingdom"}.get(
            country.upper(), "country " + country.upper())
    query = " ".join(part for part in (country, topic, "news") if part)
    if query == "news":
        query = "world news"
    lines = []
    try:
        provider, hits = _keyless_news(query, max(1, min(20, int(limit))))
        lines.append(f"Headlines via {provider} ({query})")
        seen = set()
        for hit in hits:
            title = str(hit.get("title") or "").strip()
            link = str(hit.get("url") or hit.get("href") or "").strip()
            if not title or not link.startswith(("https://", "http://")) or link in seen:
                continue
            seen.add(link)
            details = " · ".join(str(value) for value in (hit.get("source"), hit.get("date")) if value)
            lines.append(f"- {title}" + (f" ({details})" if details else "") + f" | {link}")
        if not seen:
            lines.append("No matching articles returned.")
    except Exception:
        lines.append("Public news feeds are unavailable right now. Try again shortly.")
    if open_view:
        try:
            lines.append(project_view("news", country=country_code, query=topic or None))
        except Exception:
            lines.append("The original World Monitor dashboard did not start.")
    return "\n".join(lines)
