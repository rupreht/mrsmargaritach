#!/usr/bin/env bash
# Локальный запуск городского мини-сайта (<code>.stilgrad.ru) с live-reload.
#
# Городская сборка отличается от основного сайта: контент города лежит в
# city-content/<code>, а каталог, ассеты, данные, шаблоны и i18n монтируются
# рядом (см. scripts/build.sh). Без этих монтирований на превью пропадают
# модели, стили и картинки, поэтому скрипт собирает такой же временный
# mounts-конфиг, как мультисборка, и запускает на нём `hugo server`.
#
# Использование:
#   scripts/run-city.sh [КОД] [--port N] [--bind АДРЕС] [--base-url URL] [-- АРГУМЕНТЫ]
#
#   КОД          — код города из city-config/<code>.toml и city-content/<code>
#                  (по умолчанию moscow или переменная окружения CITY);
#   --port, -p   — порт превью (по умолчанию 1313 или переменная PORT);
#   --bind, -b   — адрес привязки (по умолчанию 127.0.0.1; 0.0.0.0 — чтобы
#                  открыть сайт с других устройств в сети);
#   --base-url   — baseURL превью (по умолчанию Hugo подставляет
#                  http://localhost:<порт>/);
#   --help, -h   — эта справка.
#
# Всё, что идёт после `--`, передаётся `hugo server` без изменений:
#   scripts/run-city.sh ekb -- --minify
#
# Примеры:
#   scripts/run-city.sh                    # moscow на http://localhost:1313
#   scripts/run-city.sh ekb -p 1314        # ekb на http://localhost:1314
#   CITY=kazan scripts/run-city.sh         # код из переменной окружения
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

CITY="${CITY:-moscow}"
PORT="${PORT:-1313}"
BIND_ADDR="${BIND_ADDR:-127.0.0.1}"
BASE_URL=""
HUGO_ARGS=()

usage() {
  cat <<'MSG'
Локальный запуск городского мини-сайта с live-reload.

Использование:
  scripts/run-city.sh [КОД] [--port N] [--bind АДРЕС] [--base-url URL] [-- АРГУМЕНТЫ]

  КОД          код города из city-config/<code>.toml и city-content/<code>
               (по умолчанию moscow или переменная окружения CITY);
  --port, -p   порт превью (по умолчанию 1313 или переменная PORT);
  --bind, -b   адрес привязки (по умолчанию 127.0.0.1);
  --base-url   baseURL превью (по умолчанию http://localhost:<порт>/);
  --help, -h   эта справка.

После `--` аргументы уходят в `hugo server` без изменений.

Примеры:
  scripts/run-city.sh                    # moscow на http://localhost:1313
  scripts/run-city.sh ekb -p 1314        # ekb на http://localhost:1314
  CITY=kazan scripts/run-city.sh         # код из переменной окружения
MSG
}

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    -p|--port)
      if [ $# -lt 2 ]; then
        echo "Не задан порт после $1" >&2
        exit 2
      fi
      PORT="$2"
      shift 2
      ;;
    -b|--bind)
      if [ $# -lt 2 ]; then
        echo "Не задан адрес после $1" >&2
        exit 2
      fi
      BIND_ADDR="$2"
      shift 2
      ;;
    --base-url)
      if [ $# -lt 2 ]; then
        echo "Не задан URL после $1" >&2
        exit 2
      fi
      BASE_URL="$2"
      shift 2
      ;;
    --)
      shift
      HUGO_ARGS+=("$@")
      break
      ;;
    -*)
      echo "Неизвестный параметр: $1" >&2
      echo "Справка: scripts/run-city.sh --help" >&2
      exit 2
      ;;
    *)
      CITY="$1"
      shift
      ;;
  esac
done

case "$PORT" in
  ''|*[!0-9]*)
    echo "Порт должен быть числом: $PORT" >&2
    exit 2
    ;;
esac

if ! command -v hugo >/dev/null 2>&1; then
  cat >&2 <<'MSG'
hugo не найден в PATH — нужен Hugo extended ≥ 0.140.

Установка: brew install hugo
В контейнере (порт 1313 сервиса tools публикуется наружу):
  docker compose run --rm --service-ports --profile tools tools \
    bash scripts/run-city.sh moscow --bind 0.0.0.0
MSG
  exit 2
fi

CONFIG="city-config/${CITY}.toml"
CONTENT_DIR="city-content/${CITY}"
if [ ! -f "$CONFIG" ] || [ ! -d "$CONTENT_DIR" ]; then
  echo "Неизвестный город: $CITY (нет $CONFIG или $CONTENT_DIR)" >&2
  available="$(cd city-config && ls ./*.toml 2>/dev/null | sed 's#^\./##; s#\.toml$##' | sort | tr '\n' ' ')"
  echo "Доступные коды: ${available:-нет}" >&2
  exit 2
fi

# Временный конфиг монтирования — тот же набор, что в scripts/build.sh:
# контент города + общие каталог, «О бренде» и assets/static/data/layouts/i18n.
# Каталог пересоздаётся при каждом запуске и удаляется на выходе.
mounts_dir="$(mktemp -d)"
trap 'rm -rf "$mounts_dir"' EXIT

cat >"$mounts_dir/mounts.toml" <<EOF
[module]
  [[module.mounts]]
    source = "$CONTENT_DIR"
    target = "content"
  [[module.mounts]]
    source = "content/catalog"
    target = "content/catalog"
  [[module.mounts]]
    source = "content/about"
    target = "content/about"
  [[module.mounts]]
    source = "assets"
    target = "assets"
  [[module.mounts]]
    source = "static"
    target = "static"
  [[module.mounts]]
    source = "data"
    target = "data"
  [[module.mounts]]
    source = "layouts"
    target = "layouts"
  [[module.mounts]]
    source = "i18n"
    target = "i18n"
  [[module.mounts]]
    source = "archetypes"
    target = "archetypes"
EOF

SERVER_ARGS=(
  --config "hugo.toml,$CONFIG,$mounts_dir/mounts.toml"
  --port "$PORT"
  --bind "$BIND_ADDR"
  --disableFastRender
)
if [ -n "$BASE_URL" ]; then
  SERVER_ARGS+=(--baseURL "$BASE_URL")
fi
if [ ${#HUGO_ARGS[@]} -gt 0 ]; then
  SERVER_ARGS+=("${HUGO_ARGS[@]}")
fi

echo "Городской сайт ${CITY}: http://localhost:${PORT}/ (Ctrl+C — остановить)"
hugo server "${SERVER_ARGS[@]}"
