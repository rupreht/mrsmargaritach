/* Счётчики аналитики (Яндекс.Метрика и Google Tag Manager): грузятся только
   после согласия (FR-10, п. 2.9). */
const CONSENT_KEY = "mm_consent_v1";
const DAY = 24 * 60 * 60 * 1000;

function readConsent() {
  try {
    const raw = localStorage.getItem(CONSENT_KEY);
    if (!raw) return null;
    const data = JSON.parse(raw);
    if (!data || typeof data.analytics !== "boolean") return null;
    if (data.expires && Date.now() > data.expires) return null;
    return data;
  } catch (error) {
    return null;
  }
}

function saveConsent(analytics) {
  const data = { analytics, date: new Date().toISOString(), expires: Date.now() + 365 * DAY };
  try {
    localStorage.setItem(CONSENT_KEY, JSON.stringify(data));
  } catch (error) {
    /* приватный режим: согласие не сохраняем, аналитику не включаем */
  }
  return data;
}

function loadMetrika(id) {
  if (!id || window.__mmMetrikaLoaded) return;
  window.__mmMetrikaLoaded = true;

  // Контейнер данных электронной коммерции: объявляем до init счётчика.
  window.dataLayer = window.dataLayer || [];

  window.ym = window.ym || function () {
    (window.ym.a = window.ym.a || []).push(arguments);
  };
  window.ym.l = Date.now();

  const script = document.createElement("script");
  script.async = true;
  script.src = "https://mc.yandex.ru/metrika/tag.js";
  document.head.appendChild(script);

  window.ym(Number(id), "init", {
    clickmap: true,
    trackLinks: true,
    accurateTrackBounce: true,
    webvisor: true,
    ecommerce: true,
  });
}

/* Google Tag Manager и Google Analytics 4 (gtag.js): подключаются динамически,
   только после согласия. Оба скрипта используют общий dataLayer. */
function loadGoogleTag(gtmId, gaId) {
  const hasGtm = gtmId && !window.__mmGtmLoaded;
  const hasGa = gaId && !window.__mmGaLoaded;
  if (!hasGtm && !hasGa) return;

  window.dataLayer = window.dataLayer || [];
  window.gtag = window.gtag || function () {
    window.dataLayer.push(arguments);
  };

  if (hasGtm) {
    window.__mmGtmLoaded = true;
    // Обязательное событие GTM: без него не срабатывают встроенные триггеры
    // Container Loaded / Page View.
    window.dataLayer.push({ "gtm.start": new Date().getTime(), event: "gtm.js" });

    const script = document.createElement("script");
    script.async = true;
    script.src = `https://www.googletagmanager.com/gtm.js?id=${encodeURIComponent(gtmId)}`;
    document.head.appendChild(script);
  }

  if (hasGa) {
    window.__mmGaLoaded = true;
    window.gtag("js", new Date());
    window.gtag("config", gaId);

    const script = document.createElement("script");
    script.async = true;
    script.src = `https://www.googletagmanager.com/gtag/js?id=${encodeURIComponent(gaId)}`;
    document.head.appendChild(script);
  }
}

export function trackGoal(goal, params) {
  if (window.__mmGtmLoaded) {
    window.dataLayer = window.dataLayer || [];
    window.dataLayer.push({ event: "mm_goal", goal, ...(params || {}) });
  }

  if (window.__mmGaLoaded && typeof window.gtag === "function") {
    window.gtag("event", goal, params || {});
  }

  if (typeof window.ym !== "function") return;
  const id = document.body.dataset.metrikaId;
  if (!id) return;
  window.ym(Number(id), "reachGoal", goal, params || {});
}

export function initConsent() {
  const banner = document.querySelector("[data-consent-banner]");
  const metrikaId = banner?.dataset.metrikaId || "";
  const gtmId = banner?.dataset.gtmId || "";
  const gaId = banner?.dataset.gaId || "";
  const loadAnalytics = () => {
    loadMetrika(metrikaId);
    loadGoogleTag(gtmId, gaId);
  };
  const stored = readConsent();

  if (stored) {
    if (stored.analytics) loadAnalytics();
    return;
  }

  if (!banner) return;
  banner.hidden = false;
  document.body.classList.add("has-cookie-banner");

  banner.addEventListener("click", (event) => {
    const button = event.target.closest("[data-consent]");
    if (!button) return;
    const analytics = button.dataset.consent === "accept";
    saveConsent(analytics);
    if (analytics) loadAnalytics();
    banner.hidden = true;
    document.body.classList.remove("has-cookie-banner");
  });
}

export function resetConsent() {
  try {
    localStorage.removeItem(CONSENT_KEY);
  } catch (error) {
    /* ничего не делаем: баннер покажется при следующей загрузке */
  }
  window.location.reload();
}
