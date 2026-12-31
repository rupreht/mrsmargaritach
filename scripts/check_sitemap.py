#!/usr/bin/env python3
"""Проверка sitemap.xml собранного сайта Hugo.

Инвариант: каждый URL в sitemap должен быть self-canonical — canonical
страницы в сборке совпадает с <loc> этой страницы. Так sitemap не спорит с
canonical: на городских поддоменах общий каталог и «О бренде» канонизированы
на основной домен и потому в городскую sitemap не попадают.

Проверяются основная sitemap и sitemap каждого города из <root>/cities/*/.

Запуск:
    python3 scripts/check_sitemap.py [public_dir]

Коды выхода:
    0 — ошибок нет;
    1 — есть ошибки;
    2 — каталог сборки не найден.
"""
from __future__ import annotations

import argparse
import sys
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlparse


class CanonicalParser(HTMLParser):
    """Достаёт href у <link rel="canonical">."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.canonical = ""

    def handle_starttag(self, tag, attrs):
        attributes = {name.lower(): value or "" for name, value in attrs}
        if (
            tag == "link"
            and attributes.get("rel", "").lower() == "canonical"
            and not self.canonical
        ):
            self.canonical = attributes.get("href", "")


def canonical_of(path: Path) -> str:
    parser = CanonicalParser()
    parser.feed(path.read_text(encoding="utf-8"))
    return parser.canonical


def local_page(sitemap: Path, loc: str) -> Path:
    """Путь к index.html в сборке для URL из этой sitemap."""
    url_path = urlparse(loc).path.lstrip("/")
    base = sitemap.parent
    if url_path.endswith("/") or not url_path:
        return base / url_path / "index.html"
    return base / url_path


def check_sitemap(path: Path, errors: list[str]) -> int:
    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as exc:
        errors.append(f"{path}: некорректный XML — {exc}")
        return 0

    ns = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}
    locs = [el.text.strip() for el in root.findall("sm:url/sm:loc", ns) if el.text]
    if not locs:
        errors.append(f"{path}: sitemap пуста")
        return 0

    for loc in locs:
        page = local_page(path, loc)
        if not page.is_file():
            errors.append(f"{path}: нет файла страницы для {loc} ({page})")
            continue
        canonical = canonical_of(page)
        if canonical != loc:
            errors.append(
                f"{path}: {loc} не self-canonical — canonical={canonical or 'нет'}"
            )
    return len(locs)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", default="public", help="каталог сборки")
    args = parser.parse_args()

    root = Path(args.root)
    if not root.is_dir():
        print(f"Каталог сборки не найден: {root}", file=sys.stderr)
        return 2

    main_sitemap = root / "sitemap.xml"
    sitemaps = [main_sitemap] if main_sitemap.is_file() else []
    sitemaps += sorted((root / "cities").glob("*/sitemap.xml"))

    errors: list[str] = []
    if not main_sitemap.is_file():
        errors.append(f"{main_sitemap}: файл не найден")

    total_urls = 0
    city_count = 0
    for sitemap in sitemaps:
        if sitemap.parent != root:
            city_count += 1
        total_urls += check_sitemap(sitemap, errors)

    if errors:
        print("\n".join(errors))
        return 1
    print(
        f"Sitemap и canonical согласованы: {len(sitemaps)} sitemap "
        f"(основная + {city_count} городов), {total_urls} URL"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
