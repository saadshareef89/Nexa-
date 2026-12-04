"""Read legacy trip records and provide text data used by remote chat."""
import json
import re
import sqlite3
from contextlib import closing
from contextvars import ContextVar
from datetime import datetime, timezone
from pathlib import Path

import httpx

from trek_integration import _geocode
from win_utils import get_app_root


ROOT = get_app_root()
CANCEL = ContextVar('task_view_cancel', default=None)


def check_cancelled():
    event = CANCEL.get()
    if event is not None and event.is_set():
        raise InterruptedError('Task cancelled.')


def workspace():
    cfg = json.loads((ROOT / "config.json").read_text("utf-8"))
    return ROOT / cfg.get("workspace_dir", "NexaWorkspace")


def coordinates(lat, lon):
    lat, lon = float(lat), float(lon)
    if not (-90 <= lat <= 90 and -180 <= lon <= 180):
        raise ValueError("Coordinates must be on Earth.")
    return lat, lon


def locate(place, country_code=None):
    city = _geocode(place, country_code=country_code)
    return city


def _trips():
    path = workspace() / "Trips"
    path.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(path / "itineraries.sqlite", timeout=5)
    db.execute("CREATE TABLE IF NOT EXISTS trips (id TEXT PRIMARY KEY, data TEXT NOT NULL)")
    return db


def trip_action(action, trip_id="", day=0, note=""):
    with closing(_trips()) as db, db:
        if action == "list":
            return [{"id": key, "title": json.loads(raw)["title"]} for key, raw in db.execute(
                "SELECT id,data FROM trips ORDER BY rowid DESC LIMIT 100")]
        if action == "set_day_note":
            db.execute("BEGIN IMMEDIATE")
        row = db.execute("SELECT data FROM trips WHERE id=?", (trip_id,)).fetchone()
        if not row:
            raise ValueError("Unknown local trip. List saved trips to find its ID.")
        data = json.loads(row[0])
        if action == "set_day_note":
            if not 1 <= int(day) <= len(data["cards"]):
                raise ValueError("Day is outside this itinerary.")
            data["cards"][int(day)-1]["note"] = str(note)[:2000]
            db.execute("UPDATE trips SET data=? WHERE id=?", (json.dumps(data), trip_id))
        elif action != "read":
            raise ValueError("Unknown trip action.")
        return data


def forecast(latitude, longitude, days=5, *, place=""):
    lat, lon = coordinates(latitude, longitude)
    response = httpx.get("https://api.open-meteo.com/v1/forecast", params={
        "latitude": lat, "longitude": lon, "daily": "temperature_2m_max,temperature_2m_min,precipitation_probability_max",
        "timezone": "auto", "forecast_days": max(1, min(int(days), 14))}, timeout=10)
    response.raise_for_status()
    daily = response.json()["daily"]
    def value(field, i, unit):
        number = daily[field][i]
        return f"{number}{unit}" if number is not None else "unavailable"
    cards = [{"title": day, "text": f"High {value('temperature_2m_max', i, ' °C')} · Low {value('temperature_2m_min', i, ' °C')} · Rain {value('precipitation_probability_max', i, '%')}"}
             for i, day in enumerate(daily["time"])]
    title = "Forecast for " + (place or f"{lat:.2f}°, {lon:.2f}°")
    return "\n".join([title, *(c["title"] + " · " + c["text"] for c in cards)])


def earthquakes():
    response = httpx.get("https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson", timeout=10)
    response.raise_for_status()
    cards = []
    for feature in response.json()["features"][:100]:
        props = feature["properties"]
        depth = feature["geometry"]["coordinates"][2]
        stamp = datetime.fromtimestamp(props["time"]/1000, timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
        cards.append(dict(title=props["title"], text=f"{stamp} · {depth:g} km deep", url=props["url"]))
    summary = f"USGS · {len(cards)} events of magnitude 2.5+ in the past day"
    return "\n".join([summary, *(c["title"] + " · " + c["text"] for c in cards[:12])])


def direct_request(text):
    """Only unambiguous standalone requests take the provider-independent path."""
    query = text.strip().rstrip(".!?")
    trip = re.fullmatch(r"(?:please )?(?:plan|map) (?:me )?(?:a |my )?(?:road )?trip from (.+?) to (.+?)(?: for (\d+) days?)?", query, re.I)
    if trip:
        return "plan_trip", dict(origin=trip[1], destination=trip[2], days=int(trip[3] or 5))
    news = re.fullmatch(r"(?:(?:show|tell|give) me (?:the )?)?(?:latest |world |today.s )?news(?: (?:about|in|on) (.+))?", query, re.I)
    if news:
        return "world_monitor_news", dict(topic=news[1] or "")
    weather = re.fullmatch(r"(?:(?:show me|what.s) (?:the )?)?(?:weather|forecast) (?:in|for) (.+)", query, re.I)
    if weather:
        return "place_forecast", dict(place=weather[1])
    if re.fullmatch(r"(?:show (?:me )?)?(?:recent |latest )?earthquakes", query, re.I):
        return "recent_earthquakes", {}
    globe = re.fullmatch(r"(?:open|show)(?: me)? (?:the |a )?(?:3d )?globe(?: (?:over|of) (.+))?", query, re.I)
    if globe:
        return "place_globe", dict(place=globe[1] or "")
    return None
