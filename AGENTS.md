# AGENTS.md — сайт «Маргарита Чистова»

Инструкции для ИИ-агента в этом репозитории. Полное описание проекта —
[`README.md`](README.md); он первичен, при расхождении верь коду и README.

## О проекте

Статический сайт бренда женских рубашек больших размеров (54–74): основной домен
`stilgrad.ru` + 16 городских поддоменов (`<code>.stilgrad.ru`) + CDN-хост
`cdn.stilgrad.ru`. Задача сайта — не продавать онлайн, а перевести посетительницу
в личный диалог (Telegram, VK, WhatsApp, MAX). Корзины, форм и сбора ПД нет.

- Стек: Hugo extended **0.172.2** (пин в `Dockerfile` и всех workflow), Markdown +
  YAML, SCSS через Hugo Pipes, ванильный ES2020. Node для сборки сайта не нужен.
- Контент: `content/`, `data/`, `city-content/`, `city-config/`, `layouts/`, `assets/`.
- Документы: `docs/tz.md`, `docs/implementation_plan.md`,
  `docs/implementation_checklist.md`, `docs/SEO.md`, `docs/rich-results-plan.md`.
- История изменений: `CHANGELOG.md` (Keep a Changelog, записи на русском).

## Правила работы

Обязательны для каждой задачи (продублировано из `.clinerules`):

- Вноси только минимально необходимые, чистые правки.
- Перед применением изменений (или сразу после анализа) кратко напиши: в каких
  файлах найдена проблема и в чём причина.
- Git: перед изменениями `git checkout main && git pull origin main` и новая ветка
  `git checkout -b <тип>/<краткое-описание>` (`fix/…`, `chore/…`, `docs/…`,
  `feat/…`, `ci/…`, `content/…`). В `main` не коммитить. После работы — `git commit`
  с осмысленным сообщением (что и зачем).
- Отвечай пользователю по-русски; тон — как в CHANGELOG и README.
- Не трогай `public/`, `dist/`, `resources/`, `.lighthouseci/` — это артефакты
  сборки (в `.gitignore`).
- Любое изменение поведения сайта, контентной модели или документации → запись в
  `CHANGELOG.md`, раздел `[Unreleased]`, подразделы `Added` / `Changed` / `Fixed` /
  `Removed` / `Docs` / `Security`. Стиль записей — подробный: что изменилось,
  почему, где (файлы), как проверено.
- Статусы в `docs/implementation_checklist.md` менять только после проверки в коде,
  сборке или на устройстве; исправленные дефекты помечать датой, не удалять.
  Изменения по сайту дублировать в CHANGELOG.
- Документацию (`README.md`, `docs/*`) синхронизировать с фактом, если правка
  затронула описанное там поведение или структуру.

## Команды

Локальный тулчейн есть: `hugo`, `sass`, `task`, `python3` (+pyyaml), `node`,
`lychee`, `docker`. `yamllint` локально может отсутствовать — ставь через venv,
как в CI.

```bash
hugo server                      # локальный сервер, http://localhost:1313
hugo --minify --gc               # быстрая сборка в public/
bash scripts/build.sh dist       # мультисборка: основной сайт + 16 городов + CDN-набор
bash scripts/run-city.sh ekb --port 1314   # городской мини-сайт (коды городов см. ниже)
python3 scripts/check_og.py public --strict
npx --yes html-validate@11.21.1 "public/**/*.html"
python3 scripts/sync_city_domains.py       # сверка data/cities.yaml с alias.stilgrad.md
```

Через Taskfile: `task run`, `task build`, `task build:all`, `task run:city CITY=ekb
PORT=1314`, `task test:og`, `task test:og:all`, `task test:validate`, `task domains:check`.

Docker (если локальных инструментов не хватает):

```bash
docker compose run --rm --build test       # проверки как в ci.yml
docker compose run --rm --build -e CHECK_LIGHTHOUSE=1 -e CHECK_LINKS=1 test
docker compose up --build                  # nginx с собранным сайтом на :8080
```

## Проверки перед завершением

CI (`.github/workflows/ci.yml`) — это и есть тестовый набор, отдельного test-фреймворка
нет. Минимально перед сдачей:

1. `bash scripts/build.sh dist` (или `hugo --minify --gc`) — без ошибок и `WARN deprecated`.
2. `python3 scripts/check_og.py dist --strict` — 0 ошибок и предупреждений.
3. `npx --yes html-validate@11.21.1` по собранным HTML — 0 ошибок.
4. Валидность YAML/front matter в `content/`, `city-content/`, `data/`; обязательные
   поля моделей (`price:`, `sizes:`, `images:`, `alt:`).
5. `python3 scripts/sync_city_domains.py` — при правках городов/доменов.

Ссылки (`lychee`, `task test:html`, `links.yml`) проверяют задеплоенные адреса и в
блокирующий CI не входят — локально гоняй по необходимости. Lighthouse в CI сейчас
не блокирующий (`warn`).

## Что важно знать

- **Версия Hugo**: проект закреплён на 0.172.2 (`Dockerfile`, все workflow, README).
  Локально может стоять новее — не обновляй пин без явной задачи; при обновлении
  меняй версию везде согласованно и проверяй `WARN deprecated` и diff вывода.
- **Dart Sass обязателен** (`sass` в PATH), иначе сборка падает с
  `no Dart Sass binary found in $PATH`.
- **Индексация**: сайт запущен 22.12.2026 — `noindex = false` в `hugo.toml` и всех
  `city-config/*.toml`, `ready: true` у 16 городов в `data/cities.yaml`. Флаги не меняй
  без прямой просьбы. На dev-стенде `noindex` по-прежнему форсируется
  через `HUGO_PARAMS_NOINDEX=true`, а аналитика (Метрика и GA4) отключается пустыми `HUGO_PARAMS_METRIKAID` и `HUGO_PARAMS_GAID`.
- **Города**: 16 кодов — `chel, ekb, kazan, krd, krsk, moscow, nn, nsk, omsk, perm,
  rostov, samara, spb, ufa, vlg, voronezh`. Источник доменов и алиасов —
  `alias.stilgrad.md` (канонический хост = колонка «Основной домен»); факты —
  `data/cities.yaml`; контент — `city-content/<code>/`; конфиг — `city-config/<code>.toml`.
  Каталог и `/about/` монтируются в города из `content/catalog` и `content/about`
  (`scripts/build.sh`, `scripts/run-city.sh`). У каждого города каталог свой для
  поиска: корень, коллекции и карточки self-canonical на городе и входят в его
  `sitemap.xml` (уникальные title/description и блок доставки города). На
  `mainBaseURL` канонизирована только общая `/about/`. `ready: false`
  влияет только на индексацию, в переключателе показываются все 16 городов.
- **CDN**: медиа (`catalog/`, `photo/`) генерируется один раз в `dist/cdn/` и
  раздаётся с `cdn.stilgrad.ru`; все хосты ссылаются через `partials/cdn-url.html`
  по `MEDIA_BASE_URL`. Пустой `MEDIA_BASE_URL` — относительные ссылки (локально).
- **OG-разметка**: `og:image` резолвится партиалом `layouts/partials/og-image.html`
  по порядку `og_image` страницы → `ogImageDefault` (`static/og/og-cover.jpg`,
  1200×630 JPG) → `images[0]` → `hero.image`. Адрес из `static/` строится на хосте
  canonical. Обложки моделей портретные WebP — соцсети их не показывают, поэтому
  общий `og-cover.jpg` идёт раньше.
- **Каталог**: 2 коллекции (`classic`, `long`), 7 моделей; размеры 54–74 (11 строк в
  `data/sizes.yaml`, 72 и 74 — расчётные); цена 2 700 ₽, «Флэт Уайт» — 5 600 ₽;
  все в наличии. Новые модели — через архетипы (`archetypes/model.md`,
  `archetypes/collection.md`) и поля `fabric_id`, `sizes`, `images[].alt`.
  Проценты в составе — слитно: `97% хлопок, 3% эластан`.
- **Ссылки `tel:`/`mailto:`** в Markdown работают благодаря собственному render hook
  `layouts/_default/_markup/render-link.html` (`safeURL`); не удаляй его.
- **Hugo 0.169+**: `.Params.slug` и `.Params.description` устарели — используй
  `.Slug` и `.Description` (как в `single.html`, `model-card.html`, `product-data.html`).
- **Локальные секреты**: `.env` (в `.gitignore`) содержит только `SITE_BASE_URL`,
  `CDN_BASE_URL`, `CDN_HOST` — боевой прод-деплой идёт через секреты GitHub
  (`SSH_HOST`, `SSH_USER`, `SSH_KEY`, `SSH_KNOWN_HOSTS`). Ничего не деплой сам.
- **Не выдумывай факты о владелице и товаре**: реквизиты, контакты, сроки доставки,
  ПВЗ, отзывы, цены — только из существующих файлов/сообщения пользователя.
  Открытые блокеры и что осталось заполнить — в разделе «Что заполнить до запуска»
  README и «Блокеры запуска» чек-листа (MAX-ссылка, отзывы с `consent: true`,
  адрес ИП, 6 целей Метрики, юрпроверка, ККТ и т. п.).
- `.clinerules/characteristics.md` — таблица «артикул → названия цветов» для
  карточек; `.clinerules/frontend-coding.md` — исходные правила выполнения и git.
- **OpenSpec**: проектный root — `openspec/` (`specs/` — текущее поведение,
  `changes/` — планируемые изменения, `changes/archive/` — архив). Конфиг и правила
  артефактов — `openspec/config.yaml` (все артефакты и сценарии на русском).
  Маршрутизация по шагам жизненного цикла — через скиллы `openspec-*`
  (propose → apply → verify → archive). Проверка: `openspec list`, `openspec doctor`.
- **Граф знаний (graphify)**: `graphify-out/graph.json` (в `.gitignore`, локальный).
  Вопросы об архитектуре, связях файлов и контента сначала задавай графу:
  `graphify query "<вопрос>"` (или MCP-инструменты `graphify_mcp`), затем точечный
  поиск по файлам. Обновить граф после крупных правок: `graphify update .`;
  полная пересборка — по скиллу graphify. `.graphifyignore` исключает бинарные медиа
  (фото товара) из семантической экстракции. `graphify-out/GRAPH_REPORT.md` —
  отчёт (god nodes, сообщества, вопросы).
