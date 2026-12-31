# Сайт бренда «Маргарита Чистова»

Статический мини-сайт женских рубашек больших размеров (54–74). Задача сайта — не продавать онлайн, а показать вещи и перевести посетительницу в личный диалог с автором бренда.

- Концепция, аудитория и тексты: [`docs/tz.md`](docs/tz.md)
- План разработки, требования, юридический блок: [`docs/implementation_plan.md`](docs/implementation_plan.md)
- Ключевые фразы: [`docs/SEO.md`](docs/SEO.md)
- Политика безопасности и порядок сообщения об уязвимостях: [`SECURITY.md`](SECURITY.md)
- Чек-лист выполнения плана: [`docs/implementation_checklist.md`](docs/implementation_checklist.md)
- История изменений: [`CHANGELOG.md`](CHANGELOG.md)

## Стек

| Слой | Решение |
| --- | --- |
| Генератор | Hugo extended ≥ 0.140 (проект собран на 0.172.2) |
| Контент | Markdown + YAML в `content/` и `data/` |
| Стили | SCSS через Hugo Pipes (`css.Sass`), один файл, `brew install dart-sass` |
| Скрипты | ванильный ES2020, один бандл (`js.Build`), без фреймворков |
| Сборка/деплой | GitHub Actions, rsync + nginx (или Apache через `.htaccess`) |

Node.js не требуется ни для сборки, ни для работы сайта. Корзины, форм и сбора персональных данных на сайте нет.

## Локальный запуск

```bash
hugo version                 # нужен extended ≥ 0.140
hugo server                  # http://localhost:1313
bash scripts/build.sh dist   # основной сайт + городские поддомены в dist/
hugo --minify --gc --environment production
python3 scripts/check_og.py public   # проверка OG-разметки после сборки

# городской мини-сайт локально (каталог + данные + шаблоны монтируются так же,
# как в scripts/build.sh, поэтому на превью есть модели, стили и live-reload)
bash scripts/run-city.sh moscow        # http://localhost:1313
bash scripts/run-city.sh ekb --port 1314
task run:city CITY=ekb PORT=1314       # то же через Taskfile
```

Коды городов — имена файлов в `city-config/` (они же каталоги `city-content/`):
`chel`, `ekb`, `kazan`, `krd`, `krsk`, `moscow`, `nn`, `nsk`, `omsk`, `perm`,
`rostov`, `samara`, `spb`, `ufa`, `vlg`, `voronezh`. Справка по флагам —
`bash scripts/run-city.sh --help`.

Собранный сайт появляется в `public/` (каталог в `.gitignore`).

## Docker

Всё, что нужно для локальной сборки и проверок, есть в контейнерах — Hugo, Dart Sass,
Python с `yamllint`, Node, lychee и Task ставить на машину не требуется.
Сборка мультистадийная: тяжёлый builder отбрасывается, а на выходе — лёгкий образ
`nginx:stable-alpine` только со статикой.

```bash
# собранный сайт в nginx: http://localhost:8080
docker compose up --build

# то же без compose
docker build -t mrsmargaritach:local .
docker run --rm -p 8080:80 mrsmargaritach:local

# проверки как в ci.yml: сборка, YAML/front matter, поля моделей, города,
# Open Graph, html-validate (собирается из контекста — смонтированные
# каталоги не нужны, свежий код подхватывает --build)
docker compose run --rm --build test

# проверки + Lighthouse и lychee
docker compose run --rm --build -e CHECK_LIGHTHOUSE=1 -e CHECK_LINKS=1 test

# hugo server с live-reload: http://localhost:1313
# (каталог проекта монтируется в /site)
docker compose --profile tools up

# shell с тулчейном (hugo, sass, node, lychee, task)
docker compose run --rm --profile tools --entrypoint bash tools
```

Через Taskfile:

```bash
task docker:up       # сайт в nginx
task docker:test     # проверки
task docker:serve    # hugo server
task docker:shell    # shell с тулчейном
```

Стадии (`Dockerfile`):

| Стадия | Что внутри | Назначение |
| --- | --- | --- |
| `tools` | Hugo extended 0.172.2, Dart Sass, Python + yamllint, Node 22, lychee, Task | `hugo server`, ручные проверки, `task` |
| `builder` | `tools` + исходники → `bash scripts/build.sh dist` | сборка основного сайта и городов |
| `test` | `builder` + Chromium | прогон проверок `ci.yml`, Lighthouse |
| `nginx` (по умолчанию) | `nginx:stable-alpine` + `dist/` + `docker/nginx.conf` | финальный образ |

Что учесть:

- `HUGO_BASE_URL` — `baseURL` сборки, по умолчанию `http://localhost:8080/`,
  чтобы ссылки работали в локальном превью. Для образа «как в проде»:
  `HUGO_BASE_URL=https://stilgrad.ru/ docker compose build`.
- `docker/nginx.conf` — контейнерный вариант боевого `deploy/nginx.conf`: только HTTP
  (TLS терминируется снаружи), та же логика хостов `map $host $city_dir`, те же
  301 с алиасов городов. Город проверяется заголовком `Host`:
  `curl -H "Host: ekb.stilgrad.ru" http://localhost:8080/`.
- `SITE_PORT` и `HUGO_PORT` переопределяют порты `8080` и `1313`.
- Образ собирается под архитектуру хоста (`TARGETARCH`): бинарники Hugo, Dart Sass,
  Node, lychee и Task скачиваются под `amd64` или `arm64`. Мультиарх-сборка:
  `docker buildx build --platform linux/amd64,linux/arm64 -t mrsmargaritach:local .`.
- `test` собирается из контекста (`COPY . .`), поэтому проверки не зависят от
  монтирования каталогов хоста: `docker compose run --rm --build test`.
  `SKIP_BUILD=1` отключает пересборку внутри образа.
- `tools` (live-reload) требует смонтированного каталога проекта. Если Docker
  Desktop не отдаёт каталог (File sharing) или Colima запущена без монтирования
  (`colima start --mount-type virtiofs`), скрипт `dev` в контейнере скажет об
  этом прямо — вместо пустого сайта.

## Структура проекта

```text
hugo.toml                      конфигурация, меню, реквизиты, параметры
content/
  _index.md                    главная: тексты блоков
  about/index.md               о бренде
  catalog/_index.md            каталог (две коллекции-силуэта)
  catalog/classic/             коллекция «Классическая рубашка»
    _index.md                  страница коллекции
    arabica/index.md           карточка модели «Арабика»
    iceberg/index.md           карточка модели «Айсберг»
    lagoon/index.md            карточка модели «Лагуна»
    malachite/index.md         карточка модели «Малахит»
    onyx/index.md              карточка модели «Оникс»
    skyace/index.md            карточка модели «Небесный лёд»
  catalog/long/                коллекция «Удлинённая рубашка»
    _index.md                  страница коллекции
    flat-white/index.md        карточка модели «Флэт Уайт»
  delivery/index.md            доставка и возврат
  faq/index.md                 вопросы и ответы (front matter `faq`)
  offer/index.md               публичная оферта (редакция от 02.12.2026)
  privacy/index.md             политика ПД (редакция от 24.11.2026)
data/
  contacts.yaml                каналы связи и ссылки
  sizes.yaml                   размерная сетка 54–74 (11 строк)
  fabrics.yaml                 три типа ткани для блока «Ткани и качество»
  benefits.yaml                преимущества на главной
  steps.yaml                   шаги блока «Как заказать»
  home.yaml                    общие тексты главной (основной сайт и города)
  reviews.yaml                 отзывы (только consent: true)
layouts/
  _default/{baseof,single,list}.html
  _default/_markup/render-link.html  render hook ссылок (tel:/mailto: через safeURL)
  city/single.html             страницы городского мини-сайта
  index.html                   14 блоков главной
  404.html
  robots.txt
  partials/                    head, header, footer, breadcrumbs, cta,
                               contact-buttons, sticky-cta, cookie-banner,
                               model-card, fabric-card, size-table, faq, reviews,
                               seo-jsonld, og-image, lcp-image, responsive-img,
                               cdn-url, home-hero, home-sections, city-home,
                               city-switcher, city-data, product-data, phone
  shortcodes/                  note, quote, figure, cta
assets/
  scss/                        токены, база, сетка, компоненты, утилиты
  js/                          main, consent (Метрика и GA4 после согласия), ecommerce, filters
  photo/                       фото для страниц вне бандлов: photo/hero.jpg на главной
archetypes/                    шаблоны новых страниц: default, model, collection, city
static/favicon.svg             иконка сайта (SVG)
static/favicon.ico             иконка сайта для браузеров и краулеров (16/32/48)
static/og/og-cover.jpg         общее OG-превью 1200×630 (копия hero главной)
static/.htaccess               Apache-конфиг основного сайта и городов (заголовки, кэш, 404)
deploy/nginx.conf              конфиг хостинга (nginx)
deploy/cdn.htaccess            Apache-конфиг CDN-хоста (CORS + кэш)
Dockerfile                     мультистадийная сборка: tools → builder → test → nginx
compose.yaml                   compose: site (nginx), test (проверки), tools (hugo server)
docker/nginx.conf              контейнерный конфиг nginx (HTTP-only, те же map/301)
docker/site-common.conf        общие настройки серверов: заголовки, gzip, кэш, 404
docker/check.sh                проверки в контейнере по шагам ci.yml
.lighthouserc.cjs              конфиг Lighthouse CI (разделы, карточки, Москва и Екатеринбург)
.htmlvalidate.json             правила html-validate
scripts/check_og.py            валидатор OG-разметки в собранном public/
scripts/check_sitemap.py       проверка, что все URL в sitemap self-canonical
scripts/build.sh               мультисборка: основной сайт + 16 городских поддоменов + CDN-набор
scripts/build_cities_json.py   список городов для CDN и переключателя (cities.json)
scripts/run-city.sh            локальный городской сайт с live-reload (hugo server)
scripts/deploy.sh              раскладка релиза по виртуальным хостам (www-симлинки), SINGLE_HOST — dev-стенд
scripts/list_domains.py        домены из alias.stilgrad.md (--column main — канонические)
scripts/sync_city_domains.py   сверка data/cities.yaml с alias.stilgrad.md
alias.stilgrad.md              таблица городов и доменов — источник истины
city-config/<code>.toml        конфиг городской сборки: baseURL + cityCode
city-content/<code>/           городской мини-сайт: лендинг, доставка и примерка, вопросы (каталог и «О бренде» общие — из content/catalog и content/about)
data/cities.yaml               факты по городам: ПВЗ, сроки доставки, подборки моделей
.github/workflows/             ci.yml, deploy.yml, dev.yml, links.yml
.editorconfig                  отступы и кодировка для редакторов
```

## Как добавить модель

1. Создать коллекцию (если новая): `hugo new content --kind collection catalog/<collection-slug>/_index.md` (подставит поля коллекции из `archetypes/collection.md`).
2. Создать карточку из архетипа: `hugo new content --kind model catalog/<collection-slug>/<model-slug>/index.md` (подставит все поля модели) или скопировать одну из существующих моделей в коллекции.
3. Положить изображения рядом (`cover.webp` первым кадром, затем `01.webp`, `02.webp`).
4. Заполнить `title`, `article`, `color_name`, `color_hex`, `price`, `status`, `fit`, `sizes` (54–74), `fabric_id` (для трёх базовых тканей из `data/fabrics.yaml`), `details`, `images[].alt`. По желанию — `fabric`, `density`, `care`, `length_cm`: если пусто, состав и уход берутся из `data/fabrics.yaml` по `fabric_id`, длина — из таблицы размеров. Проценты в составе — слитно: `97% хлопок, 3% эластан`.
5. Запустить `hugo server` — модель появится на главной и в каталоге без правки шаблонов.

Пока изображений нет, карточка показывает цветной плейсхолдер — вёрстка не ломается.

## Городские поддомены

Шестнадцать городов живут на отдельных поддоменах — так Яндекс.Вебмастер
позволяет привязать регион к хосту. Всё собирается из одного репозитория, а
домены берутся из `alias.stilgrad.md`: канонический хост города — колонка
«Основной домен», домены по IATA и человекочитаемые отдают на него 301.

| Город | Канонический хост | Алиасы (301) |
| --- | --- | --- |
| Москва | `moscow.stilgrad.ru` | `mow`, `msk` |
| Санкт-Петербург | `spb.stilgrad.ru` | `led`, `saint-petersburg` |
| Новосибирск | `nsk.stilgrad.ru` | `ovb`, `novosibirsk` |
| Екатеринбург | `ekb.stilgrad.ru` | `svx`, `ekaterinburg` |
| Казань | `kazan.stilgrad.ru` | `kzn` |
| Красноярск | `krsk.stilgrad.ru` | `kja`, `krasnoyarsk` |
| Нижний Новгород | `nn.stilgrad.ru` | `goj`, `nizhny-novgorod` |
| Челябинск | `chel.stilgrad.ru` | `cek`, `chelyabinsk` |
| Уфа | `ufa.stilgrad.ru` | — |
| Краснодар | `krd.stilgrad.ru` | `krr`, `krasnodar` |
| Самара | `samara.stilgrad.ru` | `kuf` |
| Ростов-на-Дону | `rostov.stilgrad.ru` | `rov`, `rostov-na-donu` |
| Омск | `omsk.stilgrad.ru` | `oms` |
| Воронеж | `voronezh.stilgrad.ru` | `voz` |
| Пермь | `perm.stilgrad.ru` | `pee` |
| Волгоград | `vlg.stilgrad.ru` | `vog`, `volgograd` |

Как устроено:

- `alias.stilgrad.md` — источник доменов: `code` = «Основной домен», `aliases` = «Домен по IATA» + «Человекочитаемый домен».
- `data/cities.yaml` — единственный источник фактов: сроки, ПВЗ, подборки моделей, `ready`.
- `city-content/<code>/` — контент городского мини-сайта: лендинг, доставка и примерка, вопросы (каталог и «О бренде» общие, см. ниже).
- `city-config/<code>.toml` — `baseURL` и `params.cityCode` городской сборки.
- `scripts/build.sh` — мультисборка: `dist/` (основной сайт), `dist/cities/<code>/` (города с **полным каталогом** — одинаковая структура на всех сайтах) и `dist/cdn/` (медиа `catalog/`, `photo/` и `cities.json`). Медиа генерируется один раз и деплоится только на CDN; задаётся `MEDIA_BASE_URL` (по умолчанию — относительные ссылки для локальной разработки).
- `scripts/deploy.sh` — раскладывает один релиз по всем виртуальным хостам: основной сайт (`stilgrad.ru`), города (`<code>.stilgrad.ru`) и CDN (`cdn.stilgrad.ru` — медиа + `cities.json`). Из основного и городских хостов изображения исключаются (они на CDN), кроме общего OG-превью `/og/og-cover.jpg` — оно нужно на самих хостах для `og:image` и `Organization.image` (rsync `--include` до исключений по расширениям). `<host>/releases/<RELEASE>/` (rsync без `--delete` и с `--checksum` — перезаливка только реально изменённых файлов, повторный деплой того же тега идемпотентен), атомарный симлинк `www -> releases/<RELEASE>`, prune старых релизов и `touch <host>/reload`. ssh вызывается только неинтерактивно (`BatchMode`, `ConnectTimeout`, `ServerAlive*`), поэтому шаг не висит на приглашениях пароля/подтверждения ключа, а предупреждение о пост-квантовом KEX не засоряет лог; `RSYNC_TIMEOUT` (по умолчанию 600 с) обрывает залипшую передачу, `--stats` показывает объём по каждому хосту, ошибки подписаны именем хоста и шагом (доступ по SSH, rsync, переключение `www`).
- `scripts/build_cities_json.py` — генерирует `cities.json` (список всех городов) для CDN и выпадающего переключателя.
- `python3 scripts/sync_city_domains.py` — сверка `data/cities.yaml` с таблицей (запускается в CI).
- nginx (`deploy/nginx.conf`) — `map $host $city_dir` подставляет root, алиасы отдают 301 на канонический хост; прямые заходы на городские `/offer/` и `/privacy/` — 301 на `stilgrad.ru` (юр. документы живут на основном домене); отдельный `server` для `cdn.stilgrad.ru` (CORS + вечный кэш медиа).
- Apache (`static/.htaccess` + `deploy/cdn.htaccess`) — те же правила без nginx: security-заголовки, кэш (immutable для хэшированных ассетов, no-cache для HTML), `ErrorDocument 404`, редирект городских `/offer/` и `/privacy/` на `stilgrad.ru` (mod_rewrite, только для городских хостов), CORS и кэш медиа на CDN. Редиректы (www→apex, http→https, алиасы городов) и HTTPS настраиваются в панели хостинга.

### CDN и каталог городов

- Каталог по составу общий (сборка монтирует `content/catalog` на все хосты), но у каждого городского поддомена он свой для поиска: корень каталога, коллекции и карточки моделей self-canonical на городе, входят в городскую `sitemap.xml`, а `title`/`description` и блок доставки города (`partials/city-catalog-note.html`, факты из `data/cities.yaml`) уникальны для города. Пользователь не уходит с хоста своего города. Общая только страница «О бренде» — её `canonical` ведёт на основной домен, и в городскую sitemap она не входит. Согласованность sitemap и canonical проверяет `scripts/check_sitemap.py` в CI.
- Изображения каталога и hero генерируются один раз и раздаются с `cdn.stilgrad.ru`; все хосты ссылаются на них абсолютными URL (`partials/cdn-url.html`). `og:image` на CDN исключён из проверки `scripts/check_og.py`.
- Переключатель городов в подвале — выпадающий список **всех 16 городов** (серверный рендер + обновление из `cities.json` на CDN).


Правило публикации: `ready` в `data/cities.yaml` и `noindex` в `city-config/<code>.toml`
управляют индексацией (`ready: false` / `noindex = true` — страница закрыта). В выпадающем
переключателе показываются все 16 городов. С 22.12.2026 сайт запущен: `noindex = false`
в `hugo.toml` и всех `city-config/*.toml`, `ready: true` у всех 16 городов; факты по городам
(конкретные ПВЗ СДЭК с адресами и режимом, реальные сроки и стоимость доставки, отзывы
с согласием `consent: true`) ещё дособираются — тексты без выдуманных фактов.
Доставка — только СДЭК.



`og:image` выводится на каждой странице и разрешается партиалом `layouts/partials/og-image.html` по порядку: `og_image` во front matter страницы → общий файл `static/og/og-cover.jpg` (1200×630 JPG, параметр `ogImageDefault` в `hugo.toml`) → `images[0].src` карточки модели → `hero.image` главной. Общий файл идёт раньше обложек моделей намеренно: обложки портретные (3:4) и в WebP, а соцсети показывают только горизонтальное JPG/PNG-превью. Адрес файла из `static/` строится на хосте `canonical`, поэтому у карточек в городах `og:image` указывает на хост города вместе с `og:url`, а у общей `/about/` — на основной домен. Глобальный оверрайд — `params.ogImage` (он же `Organization.logo`), `alt` общего превью — `params.ogImageDefaultAlt`.

Проверка: `python3 scripts/check_og.py public` — запускается в CI после сборки и падает, если `og:image` нет, URL относительный, файл не найден или размеры не совпадают.

## Что заполнить до запуска

> Проверка по фактическому коду и данным на 14.12.2026.
> Легенда: ✅ готово · 🟡 частично · ⛔ не сделано / заблокировано.

| Параметр | Где | Статус |
| --- | --- | --- |
| Домен и `baseURL` | `hugo.toml` | ✅ `https://stilgrad.ru/` |
| `noindex = false` | `hugo.toml`, `city-config/*.toml` | ✅ снят 22.12.2026 — основной сайт и все 16 городов открыты для индексации |
| Номер счётчика Метрики | `hugo.toml` → `params.metrikaId` | ✅ `114730476` |
| Идентификатор потока Google Analytics 4 | `hugo.toml` → `params.gaId` | 🟡 `G-TQ75J930G5` задан, `gtag.js` грузится только после согласия; отправка данных в GA4 не проверялась |
| Цели Метрики (6 шт.) | интерфейс Метрики | 🟡 счётчик задан, цели (`click_tg`, `click_vk`, `click_wa`, `click_max`, `model_cta`, `scroll_75`) не заведены |
| Реквизиты ИП: ОГРНИП, ИНН, телефон, e-mail | `hugo.toml` → `params` | ✅ ОГРНИП `317665800159760`, ИНН `665812055864`, телефон и e-mail `stilgrad@gmail.com` заполнены и выводятся в футере, оферте и политике |
| Адрес ИП | `content/privacy`, `/offer`, `/delivery` | 🟡 указан только в политике ПД (`Екатеринбург, ул. Академика Сахарова, 29/4`) — подтвердить и продублировать в оферте, доставке и футере |
| Telegram, VK, WhatsApp, Wildberries, e-mail | `data/contacts.yaml` | 🟡 Telegram (`t.me/MargaritaChistova`), VK, WhatsApp, Wildberries и e-mail заполнены; MAX пуст (`todo: true`) — нужна ссылка-приглашение `max.ru/u/…`, по номеру +7 (912) 226-50-77 она не строится |
| Обмеры 54–74 | `data/sizes.yaml` | ✅ заполнены все размеры 54–74 (11 строк, полуобхват); строки 72 и 74 — расчётные |
| Фото съёмки | `content/**/` | 🟡 59 фото у 7 моделей (cover + галереи) и hero; финал съёмки (M3) подтвердить |
| OG-превью 1200×630 | `static/og/og-cover.jpg` | ✅ есть (копия `assets/photo/hero.jpg`, 1200×630 JPEG); `check_og.py --strict` — 0 предупреждений |
| Юридические тексты | `content/offer`, `content/privacy`, `content/delivery` | 🟡 политика — редакция от 23.12.2026 (добавлены Google Analytics, в том числе обработка вне РФ), оферта — утверждённая редакция от 02.12.2026, доставка согласована с офертой; проверки юриста и уведомления РКН не было |
| Отзывы с согласием | `data/reviews.yaml` | ⛔ реальных отзывов нет — блок «Отзывы» на главной не выводится |
| Городские факты: ПВЗ, сроки, отзывы | `data/cities.yaml` | 🟡 города открыты (`ready: true` с 22.12.2026), `pickup_points` пусты; сроки доставки заданы расчётно (1 день для Москвы, Санкт-Петербурга и Екатеринбурга + 1 день на каждые 700 км до ближайшего из них) — сверить с СДЭК |
| DNS поддоменов и wildcard TLS | панель NetAngels | ⛔ вне кода: wildcard `*.stilgrad.ru` — 16 канонических хостов, 24 алиаса и CDN-хост `cdn.stilgrad.ru` |
| Подтверждение прав в Вебмастере | `static/` или DNS | ⛔ файла подтверждения Яндекса нет; подтверждение — DNS-записью или HTML-файлом в `static/` |

## Changelog

Проект ведёт [`CHANGELOG.md`](CHANGELOG.md) в формате [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/), версии — по [Semantic Versioning](https://semver.org/lang/ru/).

Правила:

1. Любое изменение поведения сайта, контентной модели или документации попадает в раздел `[Unreleased]`.
2. Разделы — `Added`, `Changed`, `Fixed`, `Removed`, `Docs`, `Security`.
3. При релизе `[Unreleased]` превращается в версию с датой, ссылки на теги — внизу файла.
4. Запись пишется для владелицы и разработчика: что изменилось и что делать.
5. Релиз — тег версии (например, `0.1.2`) и GitHub Release: публикация Release запускает `deploy.yml`, при этом коммит тега должен иметь успешный прогон `ci` на `main`.

## Примечания

- Версия Hugo — 0.172.2: зафиксирована в `Dockerfile` (`ARG HUGO_VERSION`) и во всех workflow (`ci.yml`, `deploy.yml`, `dev.yml`, `links.yml`); локально нужна та же версия. Перед обновлением генератора смотрите `WARN deprecated` в выводе сборки — в 0.172.2 их нет.
- Сборка использует Dart Sass (транспилер по умолчанию в Hugo 0.169): локально нужен бинарник `sass`, в CI — шаг `dart sass` (`dw-labs-org/dart-sass-gha`) во всех workflow со сборкой. Без него сборка падает с `no Dart Sass binary found in $PATH`.
- Шрифты пока системные: самохостинг woff2 (Cormorant Garamond + Inter) — задача этапа M4.
- CI (`ci.yml`) собирает сайт на каждый push и PR (`scripts/build.sh`: основной сайт + 16 городов + CDN-набор), проверяет YAML и front matter, обязательные поля моделей, городские данные и сборки (`data/cities.yaml`, `scripts/sync_city_domains.py`, `cities.json`, наличие городов и CDN-набора), OG-разметку (`scripts/check_og.py --strict`) и валидность HTML (`html-validate@11.21.1`, блокирующий шаг). Lighthouse CI запускается там же, но пороги у него `warn` — сборку не блокирует. Проверки ссылок в `ci.yml` нет: lychee ходит по уже развёрнутым доменам, для push/PR это ложные падения — см. `links.yml`.
- `html-validate` запускается через `npx` и требует Node ≥ 22.22 (в CI нужная версия ставится шагом `actions/setup-node`). Сам сайт по-прежнему собирается Hugo без Node; локальный прогон — `task test:validate`.
- Lighthouse CI (`.lighthouserc.cjs`) собирает список URL из готового `public/`: главная, корень каталога, по одной карточке из каждой коллекции (`/catalog/<collection>/<model>/`) и городские лендинги Москвы и Екатеринбурга (`/cities/moscow/`, `/cities/ekb/`, константа `CITY_URL_CODES`). Модели можно добавлять, удалять и переименовывать без правки конфига. Полный обход всех страниц сборки — `LHCI_ALL_PAGES=1 npx --yes @lhci/cli@0.16.x autorun` (в разы дольше). Аудиты `is-on-https` и `redirects-http` пропущены (`collect.settings.skipAudits`) и отключены в `assert` (`"off"`): в CI сайт отдаётся по `http://localhost`, проверки HTTPS к нему неприменимы. Локально: `hugo --minify --gc && npx --yes @lhci/cli@0.16.x autorun` (нужен установленный Chrome).
- Деплой — отдельный workflow `deploy.yml`: запускается публикацией GitHub Release (`release: published`) и вручную через `workflow_dispatch` с тегом (поле `tag` или выбранный тег в «Use workflow from»; запуск по ветке отклоняется). Workflow выкачивает коммит тега и до сборки проверяет, что для него есть успешный прогон `ci` на `main` (через GitHub API, нужно право `actions: read`) — иначе деплой падает с описанием прогонов. Каталог релиза на хостинге — `<RELEASE>` = тег релиза (например, `0.1.2`), без UTC-времени; повторный деплой того же тега идемпотентен: `rsync` идёт без `--delete` и с `--checksum` — перезаливаются и перезаписываются только реально изменённые файлы, а пересборка без правок не трогает файлы на хостинге (активный релиз меняется в момент заливки). Dev-стенд не изменился — там `RELEASE` остаётся `<UTC-время>` (`YYYYMMDDHHMMSS`). Нужны секреты `SSH_HOST`, `SSH_USER`, `SSH_KEY`, `SSH_KNOWN_HOSTS` и переменные `SITE_BASE_URL`, `CDN_BASE_URL`, `CDN_HOST`. На хостинге каждый виртуальный хост — отдельный каталог в домашней директории SSH-пользователя (`stilgrad.ru/`, `moscow.stilgrad.ru/`, …): `scripts/deploy.sh` кладёт релиз в `<host>/releases/<RELEASE>`, атомарно переключает `<host>/www` и делает `touch <host>/reload`. Шаг деплоя неинтерактивный: ssh без запросов пароля и подтверждений, с таймаутами — при неверном ключе или `known_hosts` он падает сразу с сообщением «Нет доступа по SSH к …», а не висит в логе. Хранятся 5 последних релизов; откат — вручную переключить `www` на предыдущий релиз: `ssh … "ln -sfn releases/<старый-RELEASE> <host>/www"`.
- Dev-стенд — workflow `dev.yml`: каждый коммит в ветку открытого PR (события `opened`, `synchronize`, `reopened`, `ready_for_review`) и ручной запуск выкатывают ветку на `https://dev.stilgrad.ru`. Если в PR изменены только скрытые пути (файлы и каталоги, чьё имя начинается с точки: `.github/`, `.clinerules/`, `.gitignore` и т. п.) или документация (корневые `*.md` — `README.md`, `AGENTS.md`, `CHANGELOG.md`, `alias.stilgrad.md` и т. п., `docs/**`, `openspec/**`), прогон пропускается: фильтр `paths` состоит из `**` и negation-шаблонов `!.*`, `!.*/**`, `!**/.*`, `!**/.*/**`, `!*.md`, `!docs/**`, `!openspec/**`, затем положительный `static/.htaccess`; контент сайта (`content/`, `city-content/`), шаблоны, ассеты, данные и `static/.htaccess` из фильтра не исключаются; ручной `workflow_dispatch` фильтр не ограничивает. Это отдельный виртуальный хост того же хостинга — каталог `~/dev.stilgrad.ru` с той же схемой релизов (`releases/<RELEASE>` + симлинк `www`, см. `scripts/deploy.sh`), поэтому нужны ровно те же секреты (`SSH_HOST`, `SSH_USER`, `SSH_KEY`, `SSH_KNOWN_HOSTS`); переменные `DEV_HOST` и `DEV_SITE_BASE_URL` переопределяют хост и `baseURL` (по умолчанию `dev.stilgrad.ru` и `https://dev.stilgrad.ru/`). Собирается только основной сайт (`hugo --minify --baseURL … --destination dist`): медиа генерируется прямо в сборке и раздаётся с dev-хоста, поэтому превью не зависит от прод-CDN и показывает новые фото; города не собираются — их поддомены живут только на проде. `HUGO_PARAMS_NOINDEX=true` форсирует `noindex` независимо от `hugo.toml`, так что стенд закрыт от индексации даже после снятия `noindex` перед запуском; `HUGO_PARAMS_METRIKAID` и `HUGO_PARAMS_GAID` в сборке пустые — визиты превью не попадают в статистику Метрики и GA4 прода. Деплой — режим `SINGLE_HOST=dev.stilgrad.ru scripts/deploy.sh <RELEASE> dist`: весь `dist` раскладывается в один хост, совпадение `SINGLE_HOST` с `APEX_HOST`/`CDN_HOST` прерывает запуск. Стенд один на все ветки (последний выкаченный коммит; `concurrency: deploy-dev` с `cancel-in-progress`), какая ветка живёт сейчас — видно на `/dev-stand.json`; хранятся 2 последних релиза.
- `links.yml` — ручная проверка ссылок (`lychee` + issue-репорт): Actions → Links → Run workflow, плюс ночной прогон по расписанию. Собирает сайт тем же шагом `dart sass` и проверяет внешние адреса и городские поддомены, которые отвечают только после деплоя; в блокирующий `ci.yml` не входит.


