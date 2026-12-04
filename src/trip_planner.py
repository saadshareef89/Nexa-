from urllib.parse import urlencode
import httpx


def plan(origin, destination):
    with httpx.Client(timeout=12) as client:
        def get(url, **params):
            response = client.get(url, params=params)
            response.raise_for_status()
            return response.json()

        def locate(name):
            results = get("https://geocoding-api.open-meteo.com/v1/search", name=name, count=1).get("results")
            if not results:
                raise ValueError(f"No city found for {name}")
            return results[0]

        a, b = locate(origin), locate(destination)
        coordinates = ";".join(f"{city['longitude']},{city['latitude']}" for city in (a, b))
        routes = get(f"https://router.project-osrm.org/route/v1/driving/{coordinates}", overview="false").get("routes")
        if not routes:
            return "No driving route found between those cities."
        route = routes[0]
        link = "https://www.openstreetmap.org/directions?" + urlencode({"engine":"fossgis_osrm_car","route":";".join(f"{c['latitude']},{c['longitude']}" for c in (a,b))})
        result = f"{a['name']}, {a.get('country','')} to {b['name']}, {b.get('country','')}: {route['distance']/1000:.1f} km by road, estimated {route['duration']/3600:.1f} hours. Map: {link}"
        try:
            weather = get("https://api.open-meteo.com/v1/forecast", latitude=b["latitude"], longitude=b["longitude"], current="temperature_2m,precipitation")["current"]
            return result + f". Current destination weather: {weather['temperature_2m']} °C, {weather['precipitation']} mm precipitation."
        except (httpx.HTTPError, KeyError):
            return result + ". Weather unavailable."
