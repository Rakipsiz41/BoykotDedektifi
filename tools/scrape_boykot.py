#!/usr/bin/env python3
"""Build a compact, offline-friendly brand index from boykot.co.

The scraper intentionally reads only the public category pages (not every
brand detail page), keeps requests rate-limited, and stores source links for
attribution. Run it from the repository root:

    python tools/scrape_boykot.py --output data/brands.json \
        --seed BoykotDedektifi/Resources/brands.json

The generated file is consumed by the iOS app. The app never scrapes the site
itself; it downloads this JSON file from the repository's raw GitHub URL.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import time
import unicodedata
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from urllib.parse import urljoin, urlparse

import requests
from bs4 import BeautifulSoup
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

BASE_URL = "https://www.boykot.co"
USER_AGENT = (
    "BoykotDedektifi/1.0 (open-source, non-commercial brand index; "
    "+https://github.com/)"
)
# These categories exist on the site but are not linked from the home page.
EXTRA_CATEGORY_PATHS = ("/c/siyaset-18", "/c/silah-21")
SCHEMA_VERSION = 1
MAX_DESCRIPTION_LENGTH = 280


def normalize_space(value: str) -> str:
    return re.sub(r"\s+", " ", value or "").strip()


def sort_key(value: str) -> str:
    value = value.casefold()
    value = value.translate(
        str.maketrans(
            {
                "ı": "i",
                "İ": "i",
                "ş": "s",
                "ğ": "g",
                "ü": "u",
                "ö": "o",
                "ç": "c",
                "â": "a",
                "î": "i",
                "û": "u",
            }
        )
    )
    return unicodedata.normalize("NFKD", value).encode("ascii", "ignore").decode()


def make_session() -> requests.Session:
    session = requests.Session()
    session.headers.update(
        {
            "User-Agent": USER_AGENT,
            "Accept": "text/html,application/xhtml+xml",
            "Accept-Language": "tr-TR,tr;q=0.9,en;q=0.5",
        }
    )
    retries = Retry(
        total=3,
        backoff_factor=1.0,
        status_forcelist=(429, 500, 502, 503, 504),
        allowed_methods=("GET",),
    )
    session.mount("https://", HTTPAdapter(max_retries=retries))
    return session


def get_soup(session: requests.Session, url: str, delay: float) -> BeautifulSoup:
    time.sleep(delay)
    response = session.get(url, timeout=35)
    response.raise_for_status()
    if not response.encoding or response.encoding.lower() == "iso-8859-1":
        response.encoding = "utf-8"
    return BeautifulSoup(response.text, "html.parser")


def category_name_from_page(soup: BeautifulSoup, fallback: str) -> str:
    h1 = soup.select_one("h1")
    if h1:
        title = normalize_space(h1.get_text(" ", strip=True))
        title = re.sub(r"\s+Markalar[ıi]\s+Boykot\s+Listesi$", "", title)
        if title and title != "Ahilik Boykot Sorgulama Rehberi'ne Hoşgeldiniz":
            return title
    return fallback.replace("-", " ").title()


def slug_from_path(path: str) -> str:
    return urlparse(path).path.rstrip("/").split("/")[-1]


def is_category_page(soup: BeautifulSoup) -> bool:
    h1 = soup.select_one("h1")
    return bool(h1 and "Boykot Listesi" in normalize_space(h1.get_text(" ", strip=True)))


def parse_category(
    session: requests.Session,
    path: str,
    delay: float,
) -> tuple[dict[str, Any], list[dict[str, Any]]] | None:
    url = urljoin(BASE_URL, path)
    soup = get_soup(session, url, delay)
    if not is_category_page(soup):
        return None

    category_id = slug_from_path(path)
    name = category_name_from_page(soup, category_id)
    brands: dict[str, dict[str, Any]] = {}

    for row in soup.select("table tr"):
        links = [
            a
            for a in row.select('a[href*="/d/"]')
            if normalize_space(a.get_text(" ", strip=True)).lower() != "neden?"
        ]
        if not links:
            continue
        link = links[0]
        brand_name = normalize_space(link.get_text(" ", strip=True))
        href = urljoin(BASE_URL, link.get("href", ""))
        brand_id = slug_from_path(href)
        if not brand_name or not brand_id:
            continue

        description = ""
        for p in row.select("p"):
            candidate = normalize_space(p.get_text(" ", strip=True))
            if candidate:
                description = candidate
                break
        if len(description) > MAX_DESCRIPTION_LENGTH:
            description = description[: MAX_DESCRIPTION_LENGTH - 1].rstrip() + "…"

        if brand_id not in brands:
            brands[brand_id] = {
                "id": brand_id,
                "name": brand_name,
                "primaryCategoryID": category_id,
                "categoryIDs": [category_id],
                "description": description,
                "status": "boycott",
                "sourceURL": href.split("#", 1)[0],
            }

    category = {
        "id": category_id,
        "name": name,
        "sourceURL": url,
        "brandCount": len(brands),
    }
    return category, list(brands.values())


def merge_brand(existing: dict[str, Any], incoming: dict[str, Any]) -> None:
    for category_id in incoming.get("categoryIDs", []):
        if category_id not in existing["categoryIDs"]:
            existing["categoryIDs"].append(category_id)
    if len(incoming.get("description", "")) > len(existing.get("description", "")):
        existing["description"] = incoming["description"]


def build_dataset(categories: list[dict[str, Any]], brands: list[dict[str, Any]]) -> dict[str, Any]:
    merged: dict[str, dict[str, Any]] = {}
    for brand in brands:
        if brand["id"] in merged:
            merge_brand(merged[brand["id"]], brand)
        else:
            merged[brand["id"]] = brand

    # Keep the site's category order (the order in which the caller supplied
    # them) and hide categories that currently have no brands.
    categories = [c for c in categories if c.get("brandCount", 0) > 0]
    categories_by_id = {c["id"]: c for c in categories}
    ordered_categories = categories
    category_order = {c["id"]: index for index, c in enumerate(categories)}
    ordered_brands = sorted(
        merged.values(),
        key=lambda b: (
            sort_key(b["name"]),
            sort_key(b["id"]),
        ),
    )
    for brand in ordered_brands:
        brand["categoryIDs"].sort(key=lambda cid: category_order.get(cid, 999))
        primary = brand.get("primaryCategoryID")
        if primary not in categories_by_id:
            brand["primaryCategoryID"] = brand["categoryIDs"][0]
        brand["categoryNames"] = [
            categories_by_id[cid]["name"]
            for cid in brand["categoryIDs"]
            if cid in categories_by_id
        ]

    stable_payload = {
        "schemaVersion": SCHEMA_VERSION,
        "categories": ordered_categories,
        "brands": ordered_brands,
    }
    content_hash = hashlib.sha256(
        json.dumps(
            stable_payload,
            ensure_ascii=False,
            sort_keys=True,
            separators=(",", ":"),
        ).encode("utf-8")
    ).hexdigest()
    now = datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")
    return {
        "schemaVersion": SCHEMA_VERSION,
        "datasetVersion": f"{now[:10]}-{content_hash[:8]}",
        "contentHash": content_hash,
        "generatedAt": now,
        "source": {
            "name": "boykot.co",
            "url": BASE_URL,
            "termsURL": f"{BASE_URL}/terms",
            "privacyURL": f"{BASE_URL}/privacy",
            "note": (
                "Marka adları, kategoriler ve kısa açıklamalar boykot.co'daki "
                "halka açık listelerden derlenmiştir. Ayrıntılar ve kanıtlar "
                "için kaynak bağlantısını açın."
            ),
        },
        "categories": ordered_categories,
        "brands": ordered_brands,
    }


def write_if_changed(path: Path, data: dict[str, Any], force: bool = False) -> bool:
    path.parent.mkdir(parents=True, exist_ok=True)
    if not force and path.exists():
        try:
            existing = json.loads(path.read_text(encoding="utf-8"))
            if existing.get("contentHash") == data["contentHash"]:
                return False
        except (OSError, ValueError):
            pass
    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", default="data/brands.json")
    parser.add_argument("--seed", default="BoykotDedektifi/Resources/brands.json")
    parser.add_argument("--delay", type=float, default=0.4)
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    session = make_session()
    home = get_soup(session, BASE_URL + "/", args.delay)

    category_paths: list[str] = []
    for link in home.select('a[href*="/c/"]'):
        href = urljoin(BASE_URL, link.get("href", ""))
        path = urlparse(href).path
        if path and path not in category_paths:
            category_paths.append(path)
    for path in EXTRA_CATEGORY_PATHS:
        if path not in category_paths:
            category_paths.append(path)

    if not category_paths:
        print("No categories found; refusing to overwrite data.", file=sys.stderr)
        return 1

    categories: list[dict[str, Any]] = []
    all_brands: list[dict[str, Any]] = []
    failures: list[str] = []
    for index, path in enumerate(category_paths, start=1):
        print(f"[{index}/{len(category_paths)}] {path}", flush=True)
        try:
            parsed = parse_category(session, path, args.delay)
        except Exception as exc:  # noqa: BLE001 - keep going for optional pages
            print(f"  ! failed: {exc}", file=sys.stderr, flush=True)
            failures.append(path)
            continue
        if parsed is None:
            print("  - skipped (not a category page)", flush=True)
            continue
        category, brands = parsed
        categories.append(category)
        all_brands.extend(brands)
        print(f"  {len(brands)} brands", flush=True)

    if len(categories) < 20 or len(all_brands) < 500:
        print(
            "Safety check failed: too few categories or brands. "
            "Keeping the previous data file.",
            file=sys.stderr,
        )
        return 1
    if failures:
        print(
            "Safety check failed: some category pages could not be read: "
            + ", ".join(failures),
            file=sys.stderr,
        )
        return 1

    dataset = build_dataset(categories, all_brands)
    output = Path(args.output)
    changed = write_if_changed(output, dataset, force=args.force)
    seed = Path(args.seed)
    seed_changed = write_if_changed(seed, dataset, force=args.force)
    print(
        f"{len(dataset['categories'])} categories, {len(dataset['brands'])} brands. "
        f"output={'updated' if changed else 'unchanged'}, "
        f"seed={'updated' if seed_changed else 'unchanged'}",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
