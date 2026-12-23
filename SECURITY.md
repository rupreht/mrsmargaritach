# Политика безопасности сайта «Маргарита Чистова»

Статический сайт бренда женских рубашек больших размеров: основной домен
`stilgrad.ru`, 16 городских поддоменов (`<code>.stilgrad.ru` и алиасы), CDN-хост
`cdn.stilgrad.ru` и dev-стенд `dev.stilgrad.ru`. Исходники — репозиторий
`mrsmargaritach`, сборка — Hugo + GitHub Actions, выкладка — rsync по SSH на
хостинг в РФ. Оператор сайта — ИП Чистова М. В. (реквизиты — в футере, оферте и
политике ПД).

Документ описывает, как сообщить об уязвимости, что входит в область проверки,
какие меры уже приняты и какие ограничения осознанны. Состояние — на 22.12.2026.

## Как сообщить об уязвимости

- **Почта:** `stilgrad@gmail.com`, тема письма — «Безопасность сайта: <краткое
  описание>». Это основной канал.
- **GitHub:** если в репозитории включены приватные сообщения Security Advisories
  (вкладка Security → Report a vulnerability), можно отправить отчёт туда.
  Публичные issue с деталями уязвимости не создавайте.
- **Что указать:** затронутый хост и URL, шаги воспроизведения, ожидаемое и
  фактическое поведение, оценку влияния, пример запроса/ответа или скриншот,
  время проверки. Несколько находок — лучше отдельными пунктами.
- **Чего не делать:** не проверяйте уязвимости на чужих данных и чужих
  аккаунтах, не запускайте автоматические сканеры и нагрузочные проверки против
  продакшена, не публикуйте детали до исправления, не прибегайте к социальной
  инженерии.
- **Что дальше:** подтвержу получение письма и после проверки сообщу, считаю ли
  проблему уязвимостью, что и когда будет исправлено. Раскрытие деталей — по
  согласованию, после выпуска исправления. Отдельной программы bug bounty нет.

## Область действия

В области проверки:

- `stilgrad.ru`, 16 канонических городских поддоменов и их алиасы (список —
  `alias.stilgrad.md`), `cdn.stilgrad.ru`, `dev.stilgrad.ru`;
- заголовки безопасности, CSP, HSTS и редиректы в `deploy/nginx.conf`,
  `docker/nginx.conf`, `docker/site-common.conf`, `static/.htaccess`,
  `deploy/cdn.htaccess`;
- клиентский код (`assets/js/consent.js`, `assets/js/ecommerce.js`), шаблоны и
  render hooks, SRI-целостность CSS/JS, JSON-LD и Open Graph разметка;
- секреты и цепочка поставки: утечка ключей/переменных в репозиторий или
  сборку, конфигурация GitHub Actions (`.github/workflows/*.yml`), `scripts/deploy.sh`.

Вне области — к владельцам этих сервисов:

- инфраструктура хостинга (панель NetAngels), DNS, выпуск и продление
  wildcard-сертификата `*.stilgrad.ru`;
- почтовый ящик `stilgrad@gmail.com`, мессенджеры Telegram, VK, WhatsApp, MAX,
  маркетплейс Wildberries;
- «Яндекс.Метрика» (`mc.yandex.ru`), Google Tag Manager и Google Analytics
  (`googletagmanager.com`, `google-analytics.com`) и их счётчики;
- устройство и сеть посетителя, DDoS и нагрузочные атаки, социальная инженерия.

## Известные особенности и осознанные ограничения

Это не уязвимости, а следствия архитектуры сайта:

- **Нет бэкенда.** Сайт полностью статический: нет базы данных, авторизации,
  API, корзины, форм обратной связи и комментариев. Серверная инъекция,
  подделка сессии и массовый сбор данных через формы к сайту неприменимы.
- **Нет сбора персональных данных формами.** Данные обрабатываются только
  «Яндекс.Метрикой» и Google Analytics после согласия в cookie-баннере и при
  личном обращении посетителя по телефону или e-mail. Политика —
  `content/privacy/index.md`.
- **Аналитика не грузится без согласия.** `assets/js/consent.js` подключает
  `tag.js`, `gtm.js` и `gtag/js` только при `analytics: true` в `localStorage`
  (`mm_consent_v1`); отказ («Только необходимые») оставляет счётчики
  выключенными. Внешние ресурсы на страницах — только Метрика, Google Tag
  Manager и Google Analytics. Шрифты системные, внешних CDN шрифтов и скриптов
  нет.
- **CSP разрешает inline-стили.** В `style-src` есть `'unsafe-inline'` — это
  осознанный компромисс; `script-src` ограничен `'self'`,
  `https://cdn.stilgrad.ru`, `https://mc.yandex.ru` и
  `https://*.googletagmanager.com`, а `form-action` — `'none'`.
- **CDN отдаёт `Access-Control-Allow-Origin: *`.** На `cdn.stilgrad.ru` лежат
  только публичные медиа и `cities.json`; авторизации и приватных данных там
  нет.
- **Публичные реквизиты.** Телефон, e-mail, ИНН/ОГРНИП и адрес ИП намеренно
  открыты в футере, оферте, политике ПД и контактах.
- **Dev-стенд открыт по адресу.** `dev.stilgrad.ru` — публичный стенд веток
  для просмотра до мержа: он закрыт от индексации (`noindex`), счётчики Метрики
  и Google Tag Manager на нём отключены, секреты в контент не попадают. Код
  веток в PR — не секрет.

## Принятые меры

| Слой | Что сделано | Где |
| --- | --- | --- |
| Транспорт | HTTPS, TLS 1.2/1.3, 301 с HTTP на HTTPS и с www на apex, HSTS `max-age=31536000; includeSubDomains` | `deploy/nginx.conf`, `static/.htaccess` |
| Заголовки | `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy: camera=(), microphone=(), geolocation=()`, CSP с `default-src 'self'`, `base-uri 'self'`, `form-action 'none'` | те же конфиги и `docker/site-common.conf` |
| Целостность ассетов | CSS и JS собираются с `fingerprint "sha512"`; теги подключаются с `integrity` и `crossorigin="anonymous"` | `layouts/partials/head.html`, `layouts/_default/baseof.html` |
| Внешние ссылки | Внешние кнопки контактов и ссылки в разметке выходят с `rel="noopener"`; Markdown-ссылки через собственный render hook (`tel:`, `mailto:` — `safeURL`) | `layouts/partials/contact-buttons.html`, `footer.html`, `sticky-cta.html`, `layouts/_default/_markup/render-link.html` |
| Контент | Только Markdown/YAML из репозитория; пользовательского ввода, комментариев и загрузок нет; Hugo экранирует вывод, JSON-LD отдаётся через `jsonify` | `content/`, `layouts/partials/seo-jsonld.html` |
| Секреты | `.env` в `.gitignore`, в репозитории только имена переменных; секреты деплоя — в GitHub Secrets (`SSH_HOST`, `SSH_USER`, `SSH_KEY`, `SSH_KNOWN_HOSTS`), адреса — в переменных (`SITE_BASE_URL`, `CDN_BASE_URL`, `CDN_HOST`, `DEV_HOST`, `DEV_SITE_BASE_URL`) | `.gitignore`, `deploy.yml`, `dev.yml` |
| CI/CD | Минимальные `permissions` (`contents: read`, у деплоя ещё `actions: read`, у ссылок `issues: write`); действия и `lychee` закреплены по commit SHA; Dependabot обновляет Actions еженедельно | `.github/workflows/*.yml`, `.github/dependabot.yml` |
| Деплой | Только по опубликованному релизному тегу или вручную с тегом; тег проверяется на безопасные символы; перед выкладкой проверяется успешный `ci.yml` на `main`; PR из форков не получают секреты и не выкатываются на стенд; ssh неинтерактивный (`BatchMode`, `ConnectTimeout`, `ServerAlive*`), `known_hosts` из секрета, `RSYNC_TIMEOUT`; `SINGLE_HOST` не может совпасть с прод-хостами | `deploy.yml`, `dev.yml`, `scripts/deploy.sh` |
| Релизы и откат | Атомарная смена симлинка `www` после загрузки, хранение 5 последних релизов (на dev — 2), откат — переключением `www` на предыдущий релиз | `scripts/deploy.sh` |
| Стенд | `HUGO_PARAMS_NOINDEX=true` и пустой `HUGO_PARAMS_METRIKAID` — стенд закрыт от индексации и не портит статистику прода | `dev.yml` |
| Сборка и зависимости | Hugo закреплён на 0.172.2, Node.js для сайта не нужен, npm-зависимостей нет; сборка идёт из закоммиченных исходников | `Dockerfile`, `.github/workflows/*.yml`, `scripts/build.sh` |

## Проверки

Блокирующий CI (`.github/workflows/ci.yml`) на каждый push и PR:

- мультисборка `scripts/build.sh` (основной сайт, 16 городов, CDN-набор);
- `yamllint` по `data/`, валидность YAML и front matter в `content/`;
- обязательные поля моделей, сверка `data/cities.yaml` с `alias.stilgrad.md`,
  наличие городов и `cities.json`;
- `scripts/check_og.py --strict` и `html-validate@11.21.1` по собранным HTML;
- Lighthouse CI — с порогами `warn` (сборку не блокирует).

Дополнительно: `links.yml` (lychee, вручную и по ночному расписанию, не
блокирует), Dependabot для GitHub Actions (еженедельно).

Автоматического SAST/DAST, сканирования секретов, фаззинга и внешнего пентеста
нет — безопасность поддерживается ручным обзором изменений конфигов, шаблонов и
workflow. Изменения, меняющие заголовки, CSP, права workflow или доступ к
секретам, стоит проверять особенно внимательно.

## Обновление документа

При изменении заголовков, CSP, согласия на аналитику, состава секретов или
процесса деплоя обновляйте этот файл вместе с кодом и записью в `CHANGELOG.md`
(раздел `[Unreleased]`, при необходимости — `Security`).
