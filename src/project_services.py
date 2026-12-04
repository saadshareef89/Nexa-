"""Install and launch the five bundled checkouts only when needed."""
import atexit
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import threading
import time
from urllib.parse import urlencode, urlsplit
import webbrowser

import httpx

ROOT = Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) else Path(__file__).resolve().parents[1]
PROJECTS = {
    "travel": ("TREK-main", 43101),
    "geography": ("cesium-main", 43102),
    "earth": ("gods-eye-view-main", 43103),
    "news": ("worldmonitor-main", 43104),
    "weather": ("Atmos-main", 43105),
}
_locks = {module: threading.Lock() for module in PROJECTS}
_processes = {}
_addresses = {}
_ready_modules = set()
_readiness_path = {"travel": "/api/health/ready", "geography": "/Apps/Nexa/index.html",
                   "earth": "/@vite/client", "news": "/@vite/client", "weather": "/dashboard"}


def folder(module, root=None):
    name, _ = PROJECTS[module]
    projects = root or os.getenv("NEXA_PROJECTS_PATH") or ROOT / "Github_projects"
    base = Path(projects) / name
    for candidate in (base, base / name):
        if (candidate / "package.json").is_file():
            return candidate
    raise FileNotFoundError(f"No {name} project in {base}")


def install():
    node = shutil.which("node")
    npm = shutil.which("npm.cmd")
    if not node or not npm:
        raise RuntimeError("Install Node.js 24.15.0 or newer in the 24.x line.")
    version = subprocess.check_output([node, "-p", "process.versions.node"], text=True).strip()
    parts = tuple(map(int, version.split(".")))
    if parts[0] != 24 or parts < (24, 15, 0):
        raise RuntimeError(f"Node {version} found. Use Node 24.15.0 or newer in the 24.x line.")
    for name in PROJECTS:
        path = folder(name)
        print(f"Installing {name} from {path}", flush=True)
        install_env = dict(os.environ, PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD="1")
        subprocess.run([npm, "ci" if (path/"package-lock.json").exists() else "install",
                        "--cache", str(ROOT/"build"/"npm-cache"), "--no-audit", "--no-fund"],
                       cwd=path, env=install_env, check=True)
        build_env = os.environ.copy()
        cmd = [npm, "run", "build"]
        if name == "travel" and "--max-old-space-size" not in build_env.get("NODE_OPTIONS", ""):
            build_env["NODE_OPTIONS"] = (build_env.get("NODE_OPTIONS", "") + " --max-old-space-size=4096").strip()
        if name == "weather":
            cmd.extend(("--", "--webpack"))
        if name == "news":
            subprocess.run([npm, "run", "security:vite-env-secrets", "--", "--strict-local"], cwd=path,
                           env=build_env, check=True)
            cmd = [node, "node_modules/vite/bin/vite.js", "build"]
        subprocess.run(cmd, cwd=path, env=build_env, check=True)


def reachable(port):
    try:
        with socket.create_connection(("127.0.0.1", port), timeout=0.3):
            return True
    except OSError:
        return False


def ready(path, url, client):
    """Wait for a real app response after the listener begins accepting sockets."""
    try:
        response = client.get(url + path)
        return 200 <= response.status_code < 400
    except httpx.HTTPError:
        return False


def ensure(module):
    if module not in PROJECTS:
        raise ValueError("Unknown map project")
    _, port = PROJECTS[module]
    with _locks[module], httpx.Client(timeout=httpx.Timeout(8, connect=1), trust_env=False) as client:
        proc = _processes.get(module)
        if proc and proc.poll() is None:
            url, probe = _addresses[module]
            if module in _ready_modules:
                return url
            return _wait_until_ready(module, proc, url, probe, client)
        _ready_modules.discard(module)
        if reachable(port):
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as listener:
                listener.bind(("127.0.0.1", 0))
                port = listener.getsockname()[1]
        url = f"http://127.0.0.1:{port}"
        workdir = folder(module)
        env = dict(os.environ)
        for key in ("TELEGRAM_BOT_TOKEN", "NVIDIA_API_KEY", "TREK_API_TOKEN", "WORLDMONITOR_API_KEY"):
            env.pop(key,None)
        probe = _readiness_path[module]
        if module == "travel":
            if not (workdir/"server/dist/index.js").exists():
                raise RuntimeError("Run install_dependencies.bat to build TREK.")
            env.update(PORT=str(port), HOST="127.0.0.1", APP_URL=url, NODE_ENV="production",
                       COOKIE_SECURE="false", NEXA_TREK_ENABLE_MCP="1",
                       NEXA_TREK_LAUNCH_DIR=str(ROOT/"memory"/".trek-launch"),
                       NEXA_TREK_PUBLIC=str(workdir/"client/dist"),
                       NEXA_TREK_ROUTES=str(ROOT/"NexaWorkspace"/".trek-routes"))
            workdir = workdir/"server"
            node = shutil.which("node")
            if not node:
                raise RuntimeError("Install Node.js 24.15 or newer in the 24.x series to start TREK.")
            cmd = [node, "--require", "tsconfig-paths/register", "dist/index.js"]
        else:
            node = shutil.which("node")
            if not node or not (workdir/"node_modules").is_dir():
                raise RuntimeError("Run install_dependencies.bat first.")
            if module == "geography":
                if not (workdir/"Build"/"CesiumUnminified"/"Cesium.js").is_file():
                    raise RuntimeError("Build the original Cesium checkout first.")
                cmd = [node, "server.js", "--production", "--nexa", "--port", str(port)]
            elif module == "weather":
                mode = "start" if (workdir/".next"/"BUILD_ID").is_file() else "dev"
                cmd = [node, "node_modules/next/dist/bin/next", mode, "-H", "127.0.0.1", "-p", str(port)]
            else:
                env.update(DEV_PORT=str(port), BROWSER="none")
                cmd = [node, "node_modules/vite/bin/vite.js"]
                if module == "earth" and (workdir/"dist"/"index.html").is_file():
                    cmd.append("preview")
                    probe = "/"
                elif module == "news" and (workdir/"dist"/"dashboard.html").is_file():
                    env["NEXA_WM_PREVIEW"] = "1"
                    cmd.append("preview")
                    probe = "/dashboard"
                cmd.extend(("--host", "127.0.0.1", "--port", str(port), "--strictPort"))
        logs = ROOT/"NexaWorkspace"/".services"
        logs.mkdir(parents=True, exist_ok=True)
        logfile = logs / f"{module}.log"
        with logfile.open("ab") as output:
            proc = subprocess.Popen(cmd, cwd=workdir, env=env, stdout=output, stderr=subprocess.STDOUT,
                                    creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        _processes[module] = proc
        _addresses[module] = (url, probe)
        return _wait_until_ready(module, proc, url, probe, client)


def _wait_until_ready(module, proc, url, probe, client):
    from task_views import check_cancelled

    # The original dev servers can compile on the first launch.
    startup_timeout = 120 if module == "geography" else 600
    deadline = time.monotonic() + startup_timeout
    while time.monotonic() < deadline and proc.poll() is None:
        check_cancelled()
        if ready(probe, url, client):
            _ready_modules.add(module)
            check_cancelled()
            return url
        time.sleep(0.4)
    stop(module)
    logfile = ROOT / "NexaWorkspace" / ".services" / f"{module}.log"
    raise RuntimeError(f"{module} failed to start. See {logfile}.")


def stop(module):
    proc = _processes.pop(module, None)
    _addresses.pop(module, None)
    _ready_modules.discard(module)
    if proc and proc.poll() is None:
        subprocess.run(["taskkill","/PID",str(proc.pid),"/T","/F"], capture_output=True, creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))


@atexit.register
def shutdown():
    for module in list(_processes):
        try:
            stop(module)
        except OSError:
            pass


def project_view(module, latitude=None, longitude=None, altitude=100000, trip_id=None, layer=None, route=None,
                 share_token=None, location_name=None, country=None, query=None):
    from task_views import check_cancelled

    if module not in PROJECTS: raise ValueError("Unknown map project")
    if (latitude is None) != (longitude is None):
        raise ValueError("Supply both latitude and longitude")
    coords = {}
    if latitude is not None:
        lat, lon = float(latitude), float(longitude)
        if not (-90 <= lat <= 90 and -180 <= lon <= 180):
            raise ValueError("Coordinates outside Earth")
        coords = {"lat":lat, "lon":lon, "alt":max(100,min(25000000,int(altitude)))}
    if layer is not None:
        tokens = {"flights":"f","ships":"a","satellites":"s","earthquakes":"e","wildfires":"2"}
        if module != "earth" or layer not in tokens: raise ValueError("Unsupported Earth layer")
        if not coords: coords={"lat":18,"lon":75,"alt":11000000}
        coords["l"]=tokens[layer]
    if route:
        if module != "geography" or not 2 <= len(route) <= 1000:
            raise ValueError("Supply 2 to 1000 route points for geography")
        pairs=[]
        for pair in route:
            lon,lat=map(float,pair)
            if not (-180<=lon<=180 and -90<=lat<=90): raise ValueError("Invalid route point")
            pairs.append([round(lon,5),round(lat,5)])
        coords["route"]=json.dumps(pairs,separators=(",",":"))
    url = ensure(module)
    check_cancelled()
    if module == "earth" and coords:
        arguments = {"camera": {"lat": coords["lat"], "lon": coords["lon"],
                                "altitude_m": coords["alt"], "pitch_deg": -90}}
        if layer:
            arguments["layers"] = [layer]
        _, data = earth_tool("show_in_gods_eye_view", arguments)
        link = data.get("url", "")
        target_parts, base_parts = urlsplit(link), urlsplit(url)
        if (target_parts.scheme, target_parts.netloc, target_parts.path) != (
                base_parts.scheme, base_parts.netloc, "/"):
            raise RuntimeError("God's Eye View did not return a local viewer URL.")
        url = link
    elif module == "geography":
        url += "/Apps/Nexa/index.html#"+urlencode(coords)
    elif module == "weather":
        if location_name:
            coords["name"] = location_name
        url += "/dashboard?"+urlencode(coords)
    elif module == "news":
        params = {"lat":coords["lat"], "lon":coords["lon"], "zoom":5} if coords else {}
        if country and len(country) == 2 and country.isalpha(): params["country"] = country.upper()
        if query: params["q"] = query[:200]
        url += "/dashboard"
        if params: url += "?" + urlencode(params)
    elif module == "travel" and share_token:
        from urllib.parse import quote
        url += "/shared/"+quote(str(share_token),safe="")
    elif module == "travel" and trip_id:
        from urllib.parse import quote
        url += "/trips/"+quote(str(trip_id),safe="")
    target = url
    if module == "travel" and not share_token:
        from trek_integration import browser_url
        base = url.split("/trips/", 1)[0] if trip_id else url
        url = url if trip_id else base + "/dashboard"
        target = browser_url(base, url[len(base):])
    check_cancelled()
    if not webbrowser.open(target): return f"Open the {module} view at {url}"
    return f"Opened {module} view on the desktop: {url}"


def earth_mcp(method, parameters=None):
    """Call the original God's Eye View local JSON-RPC endpoint."""
    base = ensure("earth")
    with httpx.Client(timeout=httpx.Timeout(30, connect=3), trust_env=False) as client:
        with client.stream(
            "POST",
            base + "/mcp",
            json={"jsonrpc":"2.0", "id":1, "method":method, "params":parameters or {}},
            headers={"Accept":"application/json, text/event-stream"},
        ) as response:
            response.raise_for_status()
            if "text/event-stream" in response.headers.get("content-type", ""):
                payload = next((json.loads(line[5:].strip()) for line in response.iter_lines()
                                if line.startswith("data:")), None)
            else:
                response.read()
                payload = response.json()
    if not isinstance(payload, dict) or payload.get("id") != 1:
        raise RuntimeError("God's Eye View MCP did not return a matching reply.")
    if "error" in payload:
        raise RuntimeError(payload["error"].get("message", "God's Eye View MCP failed."))
    return payload["result"]


def earth_tool(name, arguments):
    result = earth_mcp("tools/call", {"name": name, "arguments": arguments})
    summary = next((item["text"] for item in result.get("content", []) if item.get("type") == "text"), "")
    if result.get("isError"):
        raise RuntimeError(summary or "God's Eye View could not complete the request.")
    return summary, result.get("structuredContent") or {}


def weather_bundle(latitude, longitude, days=3):
    with httpx.Client(timeout=25, trust_env=False) as client:
        response = client.get(ensure("weather") + "/api/weather", params={
            "lat": float(latitude), "lon": float(longitude), "forecastDays": max(1,min(14,int(days)))})
    response.raise_for_status()
    return response.json()


def weather_at(latitude, longitude, days=3):
    bundle = weather_bundle(latitude, longitude, days)
    forecasts = bundle.get("daily", {}).get("days", [])
    if not forecasts:
        raise RuntimeError("Atmos did not provide any daily forecast rows.")
    lines = []
    for item in forecasts:
        row = (f"{item['date']}: {item['conditionText']}, "
               f"high {item['temperatureMax']:g} °C, low {item['temperatureMin']:g} °C")
        probability = item.get("precipitationProbabilityMax")
        if probability is not None:
            row += f", {probability:g}% chance of precipitation"
        lines.append(row)
    return "\n".join(lines)


async def trek_call(tool="", arguments=None):
    """List or call TREK tools through the local account created by NEXA.

    Kept async for existing callers; TREK itself uses a synchronous MCP client.
    """
    from trek_integration import mcp_call, trek_tools
    if tool:
        return mcp_call(tool, arguments or {})
    return trek_tools()


if __name__ == "__main__":
    import argparse

    sys.modules["project_services"] = sys.modules[__name__]
    parser = argparse.ArgumentParser(description="Install or check the original Nexa projects.")
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--install", action="store_true")
    action.add_argument("--check", choices=PROJECTS)
    options = parser.parse_args()
    try:
        if options.install:
            install()
        else:
            module = options.check
            url = ensure(module)
            path = {"travel": "/api/health", "geography": "/Apps/Nexa/index.html",
                    "earth": "/", "news": "/dashboard", "weather": "/dashboard"}[module]
            with httpx.Client(timeout=90, trust_env=False) as client:
                response = client.get(url + path)
            response.raise_for_status()
            print(f"{module}: HTTP {response.status_code} ({len(response.content):,} bytes)")
            if module == "geography":
                with httpx.Client(timeout=10, trust_env=False) as client:
                    asset = client.head(url + "/Build/CesiumUnminified/Cesium.js")
                    asset.raise_for_status()
                    print(f"Original Cesium renderer served ({asset.headers.get('Content-Length', '?')} bytes).")
            if module == "earth":
                tools = earth_mcp("tools/list").get("tools", [])
                if not tools:
                    raise RuntimeError("God's Eye View returned an empty MCP catalog.")
                print(f"{len(tools)} tools exposed by the native MCP server.")
                _, frame = earth_tool("show_in_gods_eye_view", {
                    "camera": {"lat": 17.384, "lon": 78.456, "altitude_m": 100000, "pitch_deg": -90}
                })
                if not frame.get("url"):
                    raise RuntimeError("God's Eye View did not generate its native navigation URL.")
                print("The native tool generated a Hyderabad camera view.")
            if module == "weather":
                forecast = weather_bundle(17.384, 78.456, days=2)
                if not forecast:
                    raise RuntimeError("Atmos returned an empty forecast.")
                print("Atmos served a forecast for Hyderabad.")
            if module == "travel":
                from trek_integration import trek_tools
                tools = trek_tools()
                if not any(tool["name"] == "create_trip" for tool in tools):
                    raise RuntimeError("TREK did not advertise its create_trip tool.")
                print(f"{len(tools)} tools exposed by the native TREK MCP server.")
    except Exception as err:
        sys.exit(str(err))
