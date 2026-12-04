"""Plan real trips in the bundled TREK planner and open its interactive map.

The first desktop trip request creates a local TREK account, stores its
credentials under NexaWorkspace/.services, and reuses them afterwards. Trips
are created through TREK's own MCP tools, so the result is a normal editable
TREK itinerary, not a mock. The public share view is opened so the map loads
without a separate sign-in in the browser. TREK renders the complete road geometry.
"""
from __future__ import annotations

import asyncio
import json
import math
import os
import re
import secrets
import time
from datetime import date, timedelta
from pathlib import Path
from urllib.parse import quote

import httpx

from project_services import ROOT, ensure, project_view

STATE = ROOT / "NexaWorkspace" / ".services" / "trek_account.json"
USER_AGENT = "NexaDesktop/1.0 (local TREK trip planner)"
_TTL = 12 * 60 * 60


class TrekError(RuntimeError):
    pass


# ---------------------------------------------------------------------------
# Local account + MCP transport
# ---------------------------------------------------------------------------

def _load_state():
    try:
        data = json.loads(STATE.read_text("utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def _save_state(data):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    tmp = STATE.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, indent=2), "utf-8")
    try:
        os.chmod(tmp, 0o600)
    except OSError:
        pass
    os.replace(tmp, STATE)


def browser_url(base, path):
    """Hand an existing local TREK session to the browser once."""
    from urllib.parse import urlsplit
    if urlsplit(base).hostname != "127.0.0.1":
        raise TrekError("Nexa sign-in is available only on the local TREK instance.")
    if not re.fullmatch(r"/(?:dashboard|trips/\d+)(?:#road=[a-f0-9]{32})?", path):
        raise TrekError("Invalid TREK browser destination.")
    current = int(time.time() * 1000)
    folder = ROOT / "memory" / ".trek-launch"
    folder.mkdir(parents=True, exist_ok=True)
    for stale in folder.iterdir():
        try:
            if stale.is_file() and time.time() - stale.stat().st_mtime > 120:
                stale.unlink()
        except OSError:
            pass
    token = _account(base, browser=True)
    code = secrets.token_hex(32)
    with (folder / code).open("x", encoding="utf-8") as file:
        json.dump({"token": token, "next": path, "expires": current + 120000}, file)
    return base + "/nexa-launch/" + code


def _token_from(body, response):
    token = body.get("token") if isinstance(body, dict) else None
    if not token:
        token = response.cookies.get("trek_session")
    return token


def _account(base, *, browser=False, refresh=False):
    """Return a bearer token, registering the local NEXA account once."""
    forced = os.getenv("TREK_API_TOKEN", "").strip()
    if forced and not browser:
        return forced
    state = _load_state()
    local_email = os.getenv("TREK_LOCAL_EMAIL", "").strip()
    local_password = os.getenv("TREK_LOCAL_PASSWORD", "")
    if local_email and local_password and state.get("email") != local_email:
        state = {"email": local_email, "password": local_password}
    if not refresh and state.get("token") and time.time() - float(state.get("at", 0)) < _TTL:
        return state["token"]

    headers = {"User-Agent": USER_AGENT, "Content-Type": "application/json"}
    with httpx.Client(timeout=15, headers=headers, trust_env=False) as client:
        if state.get("email") and state.get("password"):
            response = client.post(base + "/api/auth/login", json={
                "email": state["email"], "password": state["password"]})
            if response.is_success:
                token = _token_from(response.json(), response)
                if token:
                    state.update(token=token, at=time.time())
                    _save_state(state)
                    return token
            if response.status_code not in (401, 403):
                raise TrekError("TREK login failed: " + _error_text(response))

        email = "nexa-%s@nexa.invalid" % secrets.token_hex(5)
        username = "nexa%s" % secrets.token_hex(3)
        password = "Nx!" + secrets.token_urlsafe(20)
        response = client.post(base + "/api/auth/register", json={
            "username": username, "email": email, "password": password})
        if response.status_code == 409:
            response = client.post(base + "/api/auth/register", json={
                "username": username + secrets.token_hex(2),
                "email": "nexa-%s@nexa.invalid" % secrets.token_hex(6),
                "password": password})
        if response.is_success:
            token = _token_from(response.json(), response)
            if not token:
                raise TrekError("TREK created the account but returned no session token.")
            _save_state({"email": email, "username": username, "password": password,
                         "token": token, "at": time.time()})
            return token

        raise TrekError("TREK account setup failed: " + _error_text(response) +
                        ". For an existing local account, set TREK_LOCAL_EMAIL and TREK_LOCAL_PASSWORD in Nexa's .env.")


def _error_text(response):
    try:
        body = response.json()
        if isinstance(body, dict) and body.get("error"):
            return str(body["error"])
    except ValueError:
        pass
    return (response.text or "").strip()[:300] or "HTTP %s" % response.status_code


def _mcp_once(base, token, tool, arguments):
    async def invoke(session):
        result = await session.call_tool(tool, arguments or {})
        texts = [item.text for item in result.content if getattr(item, "type", "") == "text"]
        return "\n".join(texts), bool(getattr(result, "isError", False))

    return _mcp_request(base, token, invoke)


def _mcp_request(base, token, invoke):
    from mcp import ClientSession
    from mcp.client.streamable_http import streamablehttp_client

    def local_client(**kwargs):
        return httpx.AsyncClient(trust_env=False, **kwargs)

    async def run():
        async with asyncio.timeout(40):
            async with streamablehttp_client(
                base + "/mcp", headers={"Authorization": "Bearer " + token},
                timeout=15, sse_read_timeout=30, httpx_client_factory=local_client,
            ) as (read, write, _):
                async with ClientSession(read, write) as session:
                    await session.initialize()
                    return await invoke(session)

    return asyncio.run(run())


def _exception_text(exc):
    if isinstance(exc, BaseExceptionGroup):
        return " / ".join(_exception_text(error) for error in exc.exceptions)
    return str(exc).strip() or exc.__class__.__name__


def _is_auth_error(text):
    lowered = (text or "").lower()
    return any(word in lowered for word in ("unauthorized", "not authenticated", "invalid token", "401"))


def _mcp_authenticated(base, invoke):
    token = _account(base)
    try:
        return invoke(token)
    except Exception as first:
        if os.getenv("TREK_API_TOKEN", "").strip() or not _is_auth_error(_exception_text(first)):
            raise TrekError(_transport_error(first)) from first

    token = _account(base, refresh=True)
    try:
        return invoke(token)
    except Exception as second:
        raise TrekError(_transport_error(second)) from second


def mcp_call(tool, arguments=None):
    """Call a TREK MCP tool and return its decoded payload."""
    base = ensure("travel")

    def invoke(token):
        raw, is_error = _mcp_once(base, token, tool, arguments)
        if is_error:
            raise TrekError(raw.strip() or "TREK refused the request.")
        return raw

    raw = _mcp_authenticated(base, invoke)
    try:
        return json.loads(raw)
    except (TypeError, ValueError):
        return raw


def _transport_error(exc):
    if isinstance(exc, TrekError):
        return _exception_text(exc)
    text = _exception_text(exc)
    if "No module named 'mcp'" in text:
        return ("Python MCP client missing. Run install_dependencies.bat "
                "(or pip install \"mcp>=1.12,<2\").")
    return "TREK MCP unavailable: " + text[:400]


def trek_tools():
    base = ensure("travel")

    async def list_tools(session):
        listed = await session.list_tools()
        return [{"name": tool.name, "description": tool.description,
                 "inputSchema": tool.inputSchema} for tool in listed.tools]

    return _mcp_authenticated(base, lambda token: _mcp_request(base, token, list_tools))


# ---------------------------------------------------------------------------
# Geography helpers (all public, no API key)
# ---------------------------------------------------------------------------

def _haversine(a, b):
    lat1, lon1, lat2, lon2 = map(math.radians, (a[0], a[1], b[0], b[1]))
    dlat, dlon = lat2 - lat1, lon2 - lon1
    h = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    return 12742 * math.asin(math.sqrt(h))


def _geocode(name, country_code=None):
    params = {"name": name, "count": 1, "language": "en", "format": "json"}
    if country_code:
        params["countryCode"] = country_code
    response = httpx.get("https://geocoding-api.open-meteo.com/v1/search",
                         params=params,
                         headers={"User-Agent": USER_AGENT}, timeout=20)
    response.raise_for_status()
    results = response.json().get("results") or []
    if not results:
        raise TrekError("No city found for %s." % name)
    item = results[0]
    return {"name": item.get("name") or name,
            "country": item.get("country") or "",
            "latitude": float(item["latitude"]), "longitude": float(item["longitude"])}


def _road_route(a, b):
    url = ("https://router.project-osrm.org/route/v1/driving/"
           f"{a['longitude']},{a['latitude']};{b['longitude']},{b['latitude']}")
    try:
        response = httpx.get(url, params={"overview": "full", "geometries": "geojson"},
                             headers={"User-Agent": USER_AGENT}, timeout=25)
        response.raise_for_status()
        route = (response.json().get("routes") or [None])[0]
        if route:
            return {"distance": float(route["distance"]), "duration": float(route["duration"]),
                    "points": route["geometry"]["coordinates"], "routed": True}
    except (httpx.HTTPError, KeyError, TypeError, ValueError):
        pass
    distance = _haversine((a["latitude"], a["longitude"]), (b["latitude"], b["longitude"])) * 1.2
    return {"distance": distance * 1000, "duration": distance / 65 * 3600,
            "points": [[a["longitude"], a["latitude"]], [b["longitude"], b["latitude"]]], "routed": False}


def _point_at(points, fraction):
    if len(points) < 2:
        return points[0]
    lengths = [_haversine(points[i][::-1], points[i + 1][::-1]) for i in range(len(points) - 1)]
    target = sum(lengths) * fraction
    walked = 0.0
    for i, length in enumerate(lengths):
        if walked + length >= target or i == len(lengths) - 1:
            t = 0 if length == 0 else (target - walked) / length
            lon = points[i][0] + (points[i + 1][0] - points[i][0]) * t
            lat = points[i][1] + (points[i + 1][1] - points[i][1]) * t
            return [lon, lat]
        walked += length
    return points[-1]


def _reverse_name(lon, lat):
    try:
        response = httpx.get("https://nominatim.openstreetmap.org/reverse",
                             params={"lat": lat, "lon": lon, "format": "jsonv2",
                                     "zoom": 10, "addressdetails": 1},
                             headers={"User-Agent": USER_AGENT}, timeout=20)
        response.raise_for_status()
        address = response.json().get("address") or {}
        for key in ("city", "town", "municipality", "county", "state_district", "state"):
            if address.get(key):
                return str(address[key])
    except (httpx.HTTPError, ValueError):
        pass
    return None


_BAD_PLACE = re.compile(
    r"(district|tehsil|taluk|subdivision|constituency|assembly|lok sabha|"
    r"railway station|metro station|bus station|airport|village|rural|"
    r"cantonment|municipal corporation|ward\b|pin code|post office)", re.I)


def _wiki_places(lat, lon, radius=15000, limit=10, avoid=()):
    params = {"action": "query", "generator": "geosearch",
              "ggscoord": f"{lat}|{lon}", "ggsradius": radius, "ggslimit": limit,
              "prop": "coordinates|pageimages|extracts|info",
              "exintro": 1, "explaintext": 1, "inprop": "url",
              "format": "json", "formatversion": 2}
    try:
        response = httpx.get("https://en.wikipedia.org/w/api.php", params=params,
                             headers={"User-Agent": USER_AGENT}, timeout=20)
        response.raise_for_status()
        pages = response.json().get("query", {}).get("pages") or []
    except (httpx.HTTPError, ValueError):
        return []
    found = []
    for page in sorted(pages, key=lambda p: p.get("index", 99)):
        title = (page.get("title") or "").strip()
        if not title or _BAD_PLACE.search(title) or title in avoid:
            continue
        coords = page.get("coordinates") or []
        if not coords:
            continue
        description = re.sub(r"\s+", " ", page.get("extract") or "").strip()
        found.append({"name": title[:180],
                      "latitude": float(coords[0]["lat"]),
                      "longitude": float(coords[0]["lon"]),
                      "description": description[:500]})
    return found


def _attractions(city, count=2):
    places = _wiki_places(city["latitude"], city["longitude"], limit=12)
    picked = []
    seen = set()
    for place in places:
        key = place["name"].casefold()
        if key in seen:
            continue
        seen.add(key)
        picked.append(place)
        if len(picked) >= count:
            break
    if not picked:
        picked.append({"name": city["name"], "latitude": city["latitude"],
                       "longitude": city["longitude"],
                       "description": "City centre and starting point for the day."})
    return picked


# ---------------------------------------------------------------------------
# Trip creation
# ---------------------------------------------------------------------------

def _dates(start_date, end_date, days):
    days = int(days or 5)
    if not 1 <= days <= 30:
        raise TrekError("Trip length must be between one and thirty days.")
    if start_date:
        start = date.fromisoformat(str(start_date))
        end = date.fromisoformat(str(end_date)) if end_date else start + timedelta(days=days - 1)
        days = (end - start).days + 1
        if not 1 <= days <= 30:
            raise TrekError("Choose dates in order spanning one to thirty days.")
        return start.isoformat(), end.isoformat(), days
    if end_date:
        end = date.fromisoformat(str(end_date))
        start = end - timedelta(days=days - 1)
        return start.isoformat(), end.isoformat(), days
    return None, None, days


def _build_stops(a, b, route, days):
    """Pick intermediate stops along the driving route, spaced evenly."""
    middle = max(0, days - 2)
    stops = []
    if not middle:
        return stops
    for i in range(1, middle + 1):
        fraction = i / (middle + 1)
        point = _point_at(route["points"], fraction)
        name = _reverse_name(point[0], point[1])
        if not name:
            continue
        key = name.casefold()
        if any(stop["name"].casefold() == key for stop in stops):
            continue
        stops.append({"name": name, "latitude": point[1], "longitude": point[0],
                      "country": ""})
        time.sleep(1.1)  # Nominatim usage policy: at most one request per second
    return stops


def plan_trip(origin, destination, days=5, start_date=None, end_date=None,
              currency="INR", open_view=True):
    """Create a TREK trip with real places along the route and open its map.

    Displays the complete driving geometry in TREK itself.
    """
    from task_views import check_cancelled

    origin = str(origin or "").strip()
    destination = str(destination or "").strip()
    if not origin or not destination:
        raise TrekError("Both an origin and a destination are required.")

    start, end, days = _dates(start_date, end_date, days)
    check_cancelled()
    a = _geocode(origin)
    b = _geocode(destination)
    route = _road_route(a, b)
    check_cancelled()
    stops = _build_stops(a, b, route, days)
    day_places = [[] for _ in range(days)]
    day_places[0].extend(_attractions(a, 2))
    for index, stop in enumerate(stops[:max(0, days - 2)]):
        day_places[1 + index].extend(_attractions(stop, 2))
    day_places[-1].extend(_attractions(b, 2))

    # Every day should have something to open on the map.
    for index in range(days):
        if not day_places[index] and stops:
            stop = stops[min(index - 1, len(stops) - 1)]
            day_places[index].append({"name": stop["name"], "latitude": stop["latitude"],
                                      "longitude": stop["longitude"],
                                      "description": "Road stop between %s and %s." % (a["name"], b["name"])})

    title = "%s to %s" % (a["name"], b["name"])
    via = ", ".join(stop["name"] for stop in stops) or "the direct route"
    description = ("NEXA road trip from %s to %s via %s. %.0f km, about %.1f hours of driving." %
                   (a["name"], b["name"], via, route["distance"] / 1000, route["duration"] / 3600))
    arguments = {"title": title, "description": description, "currency": currency}
    if start:
        arguments.update(start_date=start, end_date=end)
    else:
        arguments["day_count"] = days

    check_cancelled()
    try:
        created = mcp_call("create_trip", arguments)
    except TrekError as exc:
        raise TrekError(str(exc) + " | Trip plan: " + description)
    trip = created.get("trip") if isinstance(created, dict) else None
    if not isinstance(trip, dict) or not trip.get("id"):
        raise TrekError("TREK did not return the created trip: %s" % str(created)[:300])
    trip_id = trip["id"]

    summary = mcp_call("get_trip_summary", {"tripId": trip_id})
    day_rows = (summary or {}).get("days") or []
    day_rows = sorted(day_rows, key=lambda row: row.get("day_number") or 0)
    while len(day_rows) < days:
        made = mcp_call("create_day", {"tripId": trip_id})
        day_rows.append((made or {}).get("day") or {})
    day_rows = [row for row in day_rows if row.get("id")][:days]

    placed = 0
    errors = []
    for index, places in enumerate(day_places):
        if index >= len(day_rows):
            break
        day_id = day_rows[index]["id"]
        for place in places:
            try:
                mcp_call("create_and_assign_place", {
                    "tripId": trip_id, "dayId": day_id, "name": place["name"],
                    "description": place.get("description") or None,
                    "lat": place.get("latitude"), "lng": place.get("longitude")})
                placed += 1
            except TrekError as exc:
                errors.append("%s: %s" % (place["name"], exc))

    share_token = None
    try:
        share = mcp_call("create_share_link", {
            "tripId": trip_id, "share_map": True, "share_bookings": False,
            "share_packing": False, "share_budget": False, "share_collab": False})
        share_token = (share or {}).get("token")
    except TrekError as exc:
        errors.append("share view: %s" % exc)

    trek_url = ensure("travel") + (
        "/shared/" + quote(str(share_token), safe="") if share_token else "/trips/" + str(trip_id)
    )
    if route["routed"]:
        from uuid import uuid4
        folder = ROOT / "NexaWorkspace" / ".trek-routes"
        try:
            folder.mkdir(parents=True, exist_ok=True)
            route_id = uuid4().hex
            (folder / (route_id + ".json")).write_text(json.dumps(route["points"]), encoding="utf-8")
            trek_url += "#road=" + route_id
        except OSError as exc:
            errors.append(f"Could not save road geometry: {exc}")
    else:
        errors.append("Driving geometry unavailable. Distance and time are estimates.")

    lines = [f"Trip planned: {a['name']} to {b['name']}.",
             f"{days} days · {route['distance']/1000:.0f} km · about {route['duration']/3600:.1f} hours driving.",
             f"TREK map: {trek_url}"]
    if open_view:
        try:
            import webbrowser
            target = trek_url
            if not share_token:
                base = ensure("travel")
                target = browser_url(base, trek_url[len(base):])
            if webbrowser.open(target):
                lines.append("Opened the TREK map.")
        except (OSError, TrekError) as exc:
            errors.append(f"Could not open TREK: {exc}")
    lines.append("")
    for index, places in enumerate(day_places):
        if index >= len(day_rows):
            break
        label = "Day %d" % (index + 1)
        row_date = day_rows[index].get("date")
        if row_date:
            label += " (%s)" % str(row_date)[:10]
        names = ", ".join(place["name"] for place in places) or "free day"
        lines.append("%s: %s" % (label, names))
    if errors:
        lines.append("")
        lines.append("Warnings: " + "; ".join(errors[:4]))
    return "\n".join(lines)


def share_token(trip_id):
    """Create or fetch a public share token for an existing trip."""
    result = mcp_call("create_share_link", {
        "tripId": int(trip_id), "share_map": True, "share_bookings": False,
        "share_packing": False, "share_budget": False, "share_collab": False})
    token = (result or {}).get("token")
    if not token:
        raise TrekError("TREK did not return a share token.")
    return token


def open_trip(trip_id):
    token = share_token(trip_id)
    return project_view("travel", share_token=token)
