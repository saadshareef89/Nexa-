"""
Online Image Fetcher for NEXA v6.0
Fetches real online images from keywords, validates them with PIL, and caches them locally.
"""
import concurrent.futures, hashlib, io, json, re, sys, time, urllib.parse, urllib.request
from pathlib import Path
from typing import Any, Dict, List, Optional
from PIL import Image

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,image/apng,*/*;q=0.8",
}

_MEM_CACHE: Dict[str, List[Dict[str, Any]]] = {}


def _cache_dir(root_dir: Optional[Path] = None) -> Path:
    base = root_dir if root_dir else (Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) else Path(__file__).resolve().parent.parent)
    d = base / "assets" / "img_cache"
    d.mkdir(parents=True, exist_ok=True)
    return d


def _download_and_validate(item: Dict[str, str], cache_dir: Path, timeout: float = 6.0) -> Optional[Dict[str, Any]]:
    url = (item.get("image") or item.get("image_url") or "").strip()
    if not url.startswith("http"):
        return None
    h = hashlib.sha256(url.encode("utf-8")).hexdigest()[:16]
    cached_path = cache_dir / f"{h}.jpg"
    if cached_path.exists() and cached_path.stat().st_size > 800:
        try:
            with Image.open(cached_path) as im:
                w, ht = im.size
            return {
                "title": (item.get("title") or "Image")[:80],
                "image_url": url,
                "source": (item.get("source") or urllib.parse.urlparse(url).netloc)[:40],
                "page_url": item.get("url") or url,
                "local_path": str(cached_path),
                "width": w,
                "height": ht,
            }
        except Exception:
            pass
    try:
        req = urllib.request.Request(url, headers=HEADERS)
        raw = urllib.request.urlopen(req, timeout=timeout).read(6_000_000)
        im = Image.open(io.BytesIO(raw)).convert("RGB")
        if im.width < 60 or im.height < 60:
            return None
        if im.width > 1400:
            im = im.resize((1400, int(im.height * (1400.0 / im.width))), Image.Resampling.LANCZOS)
        im.save(cached_path, format="JPEG", quality=88, optimize=True)
        return {
            "title": (item.get("title") or "Image")[:80],
            "image_url": url,
            "source": (item.get("source") or urllib.parse.urlparse(url).netloc)[:40],
            "page_url": item.get("url") or url,
            "local_path": str(cached_path),
            "width": im.width,
            "height": im.height,
        }
    except Exception:
        return None


def _ddgs_images(keywords: str, limit: int) -> List[Dict[str, str]]:
    try:
        from ddgs import DDGS
        res = list(DDGS().images(keywords, max_results=limit))
        out = []
        for r in res:
            u = r.get("image") or r.get("thumbnail") or ""
            if u:
                out.append({
                    "title": r.get("title") or keywords,
                    "image": u,
                    "url": r.get("url") or u,
                    "source": r.get("source") or "",
                })
        return out
    except Exception:
        return []


def _bing_image_fallback(keywords: str, limit: int) -> List[Dict[str, str]]:
    try:
        q = urllib.parse.quote_plus(keywords)
        url = f"https://www.bing.com/images/search?q={q}&form=HDRSC2&first=1"
        html = urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=8).read().decode("utf-8", errors="ignore")
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&]+?)&quot;', html)
        if not murls:
            murls = re.findall(r'"murl":"(https?://[^"]+?)"', html)
        out = []
        for u in murls[:limit]:
            out.append({"title": keywords, "image": u.replace("\\/", "/"), "url": u, "source": urllib.parse.urlparse(u).netloc})
        return out
    except Exception:
        return []


def fetch_images(keywords: str, count: int = 4, root_dir: Optional[Path] = None) -> List[Dict[str, Any]]:
    """Fetch up to `count` validated online images for `keywords`, with local caching."""
    kw = (keywords or "").strip()
    if not kw:
        return []
    n = max(1, min(8, int(count or 4)))
    cache_key = f"{kw.lower()}::{n}"
    if cache_key in _MEM_CACHE:
        cached = [x for x in _MEM_CACHE[cache_key] if Path(x["local_path"]).exists()]
        if cached:
            return cached[:n]

    raw_items = _ddgs_images(kw, limit=max(n * 2, 8))
    if not raw_items:
        raw_items = _bing_image_fallback(kw, limit=max(n * 2, 8))
    if not raw_items:
        return []

    cdir = _cache_dir(root_dir)
    valid: List[Dict[str, Any]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        futs = [pool.submit(_download_and_validate, it, cdir) for it in raw_items[: max(n * 2, 8)]]
        for f in concurrent.futures.as_completed(futs):
            try:
                res = f.result()
                if res:
                    valid.append(res)
                    if len(valid) >= n:
                        break
            except Exception:
                pass

    if valid:
        _MEM_CACHE[cache_key] = valid
    return valid[:n]
