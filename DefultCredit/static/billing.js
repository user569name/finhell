(() => {
  "use strict";

  const AUTH_KEY = "finhell-auth";
  const PENDING_KEY = "finhell-billing-pending";
  const $ = (id) => document.getElementById(id);
  const nf = new Intl.NumberFormat("ru-RU", { maximumFractionDigits: 0 });

  const state = {
    catalog: null,
    monetization: null,
    status: null,
    tab: "premium",
    open: false,
    busy: false,
    authMode: "login",
    lastFocused: null,
    pollTimer: null,
    toastTimer: null,
  };

  function esc(value) {
    return String(value ?? "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  function loadAuth() {
    try {
      const raw = localStorage.getItem(AUTH_KEY);
      if (!raw) return null;
      const parsed = JSON.parse(raw);
      return parsed && parsed.token ? parsed : null;
    } catch (_) {
      return null;
    }
  }

  function saveAuth(auth) {
    localStorage.setItem(AUTH_KEY, JSON.stringify(auth));
  }

  function authToken() {
    return loadAuth()?.token || "";
  }

  async function api(path, options = {}) {
    const headers = { Accept: "application/json", ...(options.headers || {}) };
    if (options.body && !headers["Content-Type"]) {
      headers["Content-Type"] = "application/json";
    }
    const token = authToken();
    if (token) headers.Authorization = `Bearer ${token}`;
    const response = await fetch(path, { ...options, headers });
    const data = await response.json().catch(() => ({}));
    if (!response.ok) {
      const detail = data.detail;
      let message =
        typeof detail === "string"
          ? detail
          : detail && typeof detail === "object"
            ? detail.message || detail.code
            : "";
      if (!message) message = `Ошибка ${response.status}`;
      const error = new Error(message);
      error.status = response.status;
      error.detail = detail;
      throw error;
    }
    return data;
  }

  function money(value) {
    return `${nf.format(Number(value) || 0)} ₽`;
  }

  function dateLabel(iso) {
    if (!iso) return "";
    const date = new Date(iso);
    if (Number.isNaN(date.getTime())) return "";
    return date.toLocaleDateString("ru-RU", { day: "numeric", month: "long", year: "numeric" });
  }

  function showToast(message, tone = "default") {
    const toast = $("billingToast");
    if (!toast) return;
    toast.textContent = message;
    toast.className = `billing-toast is-${tone}`;
    toast.hidden = false;
    window.clearTimeout(state.toastTimer);
    state.toastTimer = window.setTimeout(() => {
      toast.hidden = true;
    }, 5200);
  }

  // -------------------------------------------------------------------
  // Разметка
  // -------------------------------------------------------------------
  function injectMarkup() {
    if ($("billingModal")) return;
    const html = `
      <div class="billing-modal" id="billingModal" hidden>
        <div class="billing-backdrop" id="billingBackdrop"></div>
        <div class="billing-dialog" role="dialog" aria-modal="true" aria-labelledby="billingTitle">
          <div class="billing-head">
            <div>
              <span class="billing-kicker">ФинХелл · тарифы</span>
              <h3 id="billingTitle">Premium и токены</h3>
              <p id="billingSubtitle">Платите только за нужное: пакет токенов или подписка без рекламы.</p>
            </div>
            <button class="billing-close" id="billingClose" type="button" aria-label="Закрыть тарифы">×</button>
          </div>
          <div class="billing-tabs" role="tablist" aria-label="Тарифы">
            <button class="billing-tab is-active" id="billingTabPremium" data-billing-tab="premium" role="tab" aria-selected="true" type="button">Premium</button>
            <button class="billing-tab" id="billingTabTokens" data-billing-tab="tokens" role="tab" aria-selected="false" type="button">Токены</button>
          </div>
          <div class="billing-body">
            <div class="billing-auth" id="billingAuth" hidden>
              <div class="billing-auth-head">
                <strong>Войдите, чтобы оплатить</strong>
                <span>Покупка привяжется к вашему балансу и аккаунту.</span>
              </div>
              <form class="billing-auth-form" id="billingAuthForm" novalidate>
                <label>Email<input id="billingEmail" type="email" autocomplete="email" required placeholder="you@example.com"></label>
                <label>Пароль<input id="billingPassword" type="password" autocomplete="current-password" required minlength="8" placeholder="Минимум 8 символов"></label>
                <label id="billingNameField" hidden>Имя<input id="billingName" type="text" autocomplete="name" maxlength="120" placeholder="Как к вам обращаться"></label>
                <div class="billing-auth-actions">
                  <button type="submit" class="billing-primary" id="billingLoginBtn">Войти</button>
                  <button type="button" class="billing-ghost" id="billingRegisterBtn">Создать аккаунт</button>
                </div>
                <p class="billing-error" id="billingAuthError" hidden></p>
              </form>
            </div>
            <div class="billing-status" id="billingStatus"></div>
            <div class="billing-grid" id="billingPlans"></div>
            <p class="billing-fineprint" id="billingFineprint"></p>
          </div>
        </div>
      </div>
      <div class="billing-toast" id="billingToast" hidden role="status"></div>
    `;
    document.body.insertAdjacentHTML("beforeend", html);
  }

  // -------------------------------------------------------------------
  // Статус и тарифы
  // -------------------------------------------------------------------
  function renderHeader() {
    const button = $("premiumBtn");
    if (!button) return;
    const premium = !!state.status?.premium;
    button.classList.toggle("is-premium", premium);
    button.setAttribute(
      "aria-label",
      premium ? "Premium активен. Открыть тарифы" : "Открыть Premium и тарифы",
    );
    button.title = premium
      ? `Premium активен до ${dateLabel(state.status?.premium_until)}`
      : "Premium и пакеты токенов";
    const label = button.querySelector("[data-premium-label]");
    if (label) label.textContent = premium ? "Premium активен" : "Premium";
  }

  function renderStatus() {
    const box = $("billingStatus");
    if (!box) return;
    if (!loadAuth()) {
      box.innerHTML = `
        <div class="billing-state is-free">
          <span class="billing-state-label">Бесплатный режим</span>
          <strong>Войдите, чтобы купить</strong>
          <small>Пакеты токенов и Premium привязываются к аккаунту.</small>
        </div>`;
      return;
    }
    const status = state.status;
    if (!status) {
      box.innerHTML = `
        <div class="billing-state">
          <span class="billing-state-label">Загрузка</span>
          <strong>Проверяем баланс…</strong>
        </div>`;
      return;
    }
    if (status.premium) {
      box.innerHTML = `
        <div class="billing-state is-premium">
          <span class="billing-state-label">Premium активен</span>
          <strong>до ${esc(dateLabel(status.premium_until))}</strong>
          <small>Осталось ${nf.format(Number(status.premium_days_left) || 0)} дн. · расчёты без токенов, реклама отключена</small>
        </div>`;
      return;
    }
    box.innerHTML = `
      <div class="billing-state is-free">
        <span class="billing-state-label">Бесплатный режим</span>
        <strong>${nf.format(Number(status.tokens) || 0)} токенов</strong>
        <small>${nf.format(Number(status.effective_calculation_cost ?? status.calculation_cost) || 0)} токен за расчёт · реклама включена</small>
      </div>`;
  }

  function renderPlans() {
    const grid = $("billingPlans");
    if (!grid) return;
    const products = (state.catalog?.products || []).filter(
      (product) => product.kind === state.tab,
    );
    if (!products.length) {
      grid.innerHTML = `<div class="billing-empty">Тарифы временно недоступны.</div>`;
      return;
    }
    const premiumActive = !!state.status?.premium;
    grid.innerHTML = products
      .map((product) => {
        const featured = product.badge || product.id === "premium_12m";
        const buyLabel =
          product.kind === "premium" && premiumActive ? "Продлить" : "Купить";
        const period =
          product.kind === "premium"
            ? product.days >= 365
              ? " / год"
              : " / месяц"
            : "";
        return `
          <article class="billing-card${featured ? " is-featured" : ""}">
            ${product.badge ? `<span class="billing-card-badge">${esc(product.badge)}</span>` : ""}
            <div class="billing-card-top">
              <span class="billing-card-kind">${product.kind === "premium" ? "Подписка" : "Пакет"}</span>
              <h4>${esc(product.title)}</h4>
              <p>${esc(product.subtitle)}</p>
            </div>
            <div class="billing-price">${esc(product.price_label)}<small>${period}</small></div>
            <p class="billing-card-desc">${esc(product.description)}</p>
            <ul class="billing-features">${(product.features || [])
              .map((feature) => `<li>${esc(feature)}</li>`)
              .join("")}</ul>
            <button class="billing-buy" type="button" data-billing-buy="${esc(product.id)}">
              ${buyLabel}
            </button>
          </article>`;
      })
      .join("");
    grid.querySelectorAll("[data-billing-buy]").forEach((button) => {
      button.addEventListener("click", () => checkout(button.dataset.billingBuy));
    });
  }

  function renderAuth() {
    const box = $("billingAuth");
    if (!box) return;
    box.hidden = !!loadAuth();
    const register = state.authMode === "register";
    const nameField = $("billingNameField");
    if (nameField) nameField.hidden = !register;
    const password = $("billingPassword");
    if (password) password.autocomplete = register ? "new-password" : "current-password";
    const login = $("billingLoginBtn");
    if (login) login.textContent = register ? "Создать аккаунт и войти" : "Войти";
    const toggle = $("billingRegisterBtn");
    if (toggle) toggle.textContent = register ? "У меня есть аккаунт" : "Создать аккаунт";
    const subtitle = $("billingSubtitle");
    if (subtitle) {
      subtitle.textContent = register
        ? "Создайте аккаунт — покупка сразу привяжется к балансу."
        : "Платите только за нужное: пакет токенов или подписка без рекламы.";
    }
    const error = $("billingAuthError");
    if (error) {
      error.hidden = true;
      error.textContent = "";
    }
  }

  function renderTabs() {
    document.querySelectorAll("[data-billing-tab]").forEach((tab) => {
      const active = tab.dataset.billingTab === state.tab;
      tab.classList.toggle("is-active", active);
      tab.setAttribute("aria-selected", active ? "true" : "false");
    });
  }

  function renderFineprint() {
    const box = $("billingFineprint");
    if (!box) return;
    const provider = state.catalog?.provider;
    box.textContent =
      provider === "demo"
        ? "Демо-режим: оплата эмулируется, реальные деньги не списываются. Для приёма платежей задайте ключи ЮKassa и FINHELL_PAYMENT_PROVIDER=yookassa."
        : "Оплата проходит через ЮKassa. Чек придёт на email, указанный при оплате. Подписка активируется автоматически после подтверждения платежа.";
  }

  function renderAll() {
    renderHeader();
    renderTabs();
    renderStatus();
    renderAuth();
    renderPlans();
    renderFineprint();
    document.body.classList.toggle("has-premium", !!state.status?.premium);
  }

  // -------------------------------------------------------------------
  // Модальное окно
  // -------------------------------------------------------------------
  function openModal(tab = "premium") {
    state.tab = tab === "tokens" ? "tokens" : "premium";
    state.lastFocused = document.activeElement;
    renderAll();
    const modal = $("billingModal");
    if (modal) modal.hidden = false;
    document.body.classList.add("billing-open");
    state.open = true;
    window.requestAnimationFrame(() => $("billingClose")?.focus({ preventScroll: true }));
    if (!loadAuth()) {
      window.setTimeout(() => $("billingEmail")?.focus({ preventScroll: true }), 80);
    }
    refreshAll();
  }

  function closeModal() {
    const modal = $("billingModal");
    if (modal) modal.hidden = true;
    document.body.classList.remove("billing-open");
    state.open = false;
    if (state.lastFocused instanceof HTMLElement) {
      state.lastFocused.focus({ preventScroll: true });
    }
  }

  function trapFocus(event) {
    const modal = $("billingModal");
    if (!modal) return;
    const focusable = Array.from(
      modal.querySelectorAll(
        'button:not([disabled]), [href], input:not([disabled]), select:not([disabled]), [tabindex]:not([tabindex="-1"])',
      ),
    ).filter((element) => element.offsetParent !== null);
    if (!focusable.length) return;
    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  }

  // -------------------------------------------------------------------
  // Авторизация
  // -------------------------------------------------------------------
  async function submitAuth(event) {
    event.preventDefault();
    const email = ($("billingEmail")?.value || "").trim();
    const password = $("billingPassword")?.value || "";
    const name = $("billingName")?.value.trim() || "";
    const register = state.authMode === "register";
    const error = $("billingAuthError");
    const button = $("billingLoginBtn");
    if (error) {
      error.hidden = true;
      error.textContent = "";
    }
    if (!email || !email.includes("@")) {
      if (error) {
        error.textContent = "Введите корректный email.";
        error.hidden = false;
      }
      $("billingEmail")?.focus();
      return;
    }
    if (password.length < 8) {
      if (error) {
        error.textContent = "Пароль должен содержать минимум 8 символов.";
        error.hidden = false;
      }
      $("billingPassword")?.focus();
      return;
    }
    if (button) {
      button.disabled = true;
      button.textContent = register ? "Создаём аккаунт…" : "Входим…";
    }
    try {
      const data = await api(
        register ? "/api/v2/auth/register" : "/api/v2/auth/login",
        {
          method: "POST",
          body: JSON.stringify(register ? { email, password, name } : { email, password }),
        },
      );
      saveAuth({ token: data.token, user: data.user });
      window.dispatchEvent(new CustomEvent("finhell:auth", { detail: data.user }));
      await refreshStatus();
      renderAll();
      showToast(register ? "Аккаунт создан. Теперь можно оплатить." : "Вы вошли в аккаунт.", "success");
    } catch (err) {
      if (error) {
        error.textContent = err.message || "Не удалось войти.";
        error.hidden = false;
      }
    } finally {
      if (button) {
        button.disabled = false;
        button.textContent = register ? "Создать аккаунт и войти" : "Войти";
      }
    }
  }

  // -------------------------------------------------------------------
  // Оплата
  // -------------------------------------------------------------------
  async function checkout(productId) {
    if (state.busy) return;
    if (!loadAuth()) {
      renderAuth();
      $("billingEmail")?.focus();
      showToast("Сначала войдите или создайте аккаунт.", "error");
      return;
    }
    const buttons = document.querySelectorAll("[data-billing-buy]");
    buttons.forEach((item) => (item.disabled = true));
    state.busy = true;
    try {
      const returnPath = location.pathname.startsWith("/calculators")
        ? "/calculators"
        : "/optimizer";
      const order = await api("/api/v2/billing/checkout", {
        method: "POST",
        body: JSON.stringify({ product_id: productId, return_path: returnPath }),
      });
      try {
        localStorage.setItem(
          PENDING_KEY,
          JSON.stringify({ order_id: order.id, product_id: productId }),
        );
      } catch (_) {
        // localStorage может быть отключён
      }
      if (!order.confirmation_url) {
        throw new Error("Сервер не вернул ссылку на оплату.");
      }
      window.location.assign(order.confirmation_url);
    } catch (err) {
      showToast(err.message || "Не удалось создать платёж.", "error");
      state.busy = false;
      buttons.forEach((item) => (item.disabled = false));
    }
  }

  async function refreshStatus() {
    if (!loadAuth()) {
      state.status = null;
      return null;
    }
    try {
      const status = await api("/api/v2/billing/status");
      state.status = status;
      window.dispatchEvent(
        new CustomEvent("finhell:tokens", {
          detail: {
            ...status,
            premium: !!status.premium,
            calculation_cost: Number(status.calculation_cost) || 1,
            effective_calculation_cost:
              status.effective_calculation_cost ?? status.calculation_cost ?? 1,
          },
        }),
      );
      return status;
    } catch (_) {
      return state.status;
    }
  }

  async function pollOrder(orderId) {
    if (!orderId || !loadAuth()) return;
    window.clearTimeout(state.pollTimer);
    let attempts = 0;
    const tick = async () => {
      attempts += 1;
      try {
        const order = await api(`/api/v2/billing/orders/${encodeURIComponent(orderId)}`);
        if (order.status === "succeeded") {
          localStorage.removeItem(PENDING_KEY);
          const status = await refreshStatus();
          renderAll();
          const balance = Number(status?.tokens ?? order.tokens) || 0;
          showToast(
            order.product_kind === "premium"
              ? "Premium активирован. Расчёты теперь без токенов."
              : `Токены зачислены. Баланс: ${nf.format(balance)}.`,
            "success",
          );
          return;
        }
        if (order.status === "canceled" || order.status === "failed") {
          localStorage.removeItem(PENDING_KEY);
          showToast("Платёж не прошёл. Попробуйте ещё раз.", "error");
          return;
        }
      } catch (_) {
        // сеть может быть недоступна сразу после возврата
      }
      if (attempts >= 20) {
        showToast("Платёж обрабатывается. Нажмите «Premium», чтобы проверить статус.", "default");
        return;
      }
      state.pollTimer = window.setTimeout(tick, 2000);
    };
    tick();
  }

  function handleReturn() {
    const params = new URLSearchParams(location.search);
    const result = params.get("billing");
    const orderId = params.get("order") || "";
    if (!result) return;
    const clean = location.pathname + location.hash;
    history.replaceState({}, "", clean);
    if (result === "success") {
      showToast("Платёж принят. Проверяем зачисление…", "success");
      pollOrder(orderId);
    } else if (result === "canceled") {
      showToast("Оплата отменена. Вы можете выбрать другой тариф.", "default");
    }
  }

  // -------------------------------------------------------------------
  // Реклама и партнёрские предложения
  // -------------------------------------------------------------------
  const adsenseLoaded = { value: false };

  function loadAdsense(client) {
    if (adsenseLoaded.value || !client) return;
    adsenseLoaded.value = true;
    const script = document.createElement("script");
    script.async = true;
    script.crossOrigin = "anonymous";
    script.src =
      "https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=" +
      encodeURIComponent(client);
    document.head.appendChild(script);
  }

  function renderAds() {
    const config = state.monetization?.ads;
    const slots = document.querySelectorAll("[data-ad-slot]");
    if (!slots.length) return;
    const premium = !!state.status?.premium;
    slots.forEach((slot) => {
      const slotName = slot.dataset.adSlot || "top";
      if (!config || !config.enabled || premium) {
        slot.hidden = true;
        slot.innerHTML = "";
        return;
      }
      slot.hidden = false;
      const slotId = (config.slots || {})[slotName] || "";
      if (config.mode === "adsense" && config.adsense_client && slotId) {
        loadAdsense(config.adsense_client);
        slot.innerHTML = `
          <span class="ad-slot-label">Реклама</span>
          <ins class="adsbygoogle" style="display:block" data-ad-client="${esc(config.adsense_client)}" data-ad-slot="${esc(slotId)}" data-ad-format="auto" data-full-width-responsive="true"></ins>`;
        try {
          (window.adsbygoogle = window.adsbygoogle || []).push({});
        } catch (_) {
          // блокировщик рекламы или сеть недоступны
        }
        return;
      }
      slot.innerHTML = `
        <div class="ad-placeholder">
          <div class="ad-placeholder-copy">
            <span>Реклама</span>
            <strong>Финансовые сервисы под вашу задачу</strong>
            <p>Здесь может быть баннер AdSense, Yandex Ads или партнёрский оффер.</p>
          </div>
          <button class="billing-ghost billing-small" type="button" data-billing-open="premium">Убрать рекламу с Premium</button>
        </div>`;
    });
    document.querySelectorAll("[data-billing-open]").forEach((button) => {
      button.dataset.billingBound = "1";
    });
  }

  function renderOffers() {
    const box = $("partnerOffers");
    if (!box) return;
    const premium = !!state.status?.premium;
    const offers = state.monetization?.offers || [];
    if (premium || !offers.length) {
      box.hidden = true;
      box.innerHTML = "";
      return;
    }
    box.hidden = false;
    box.innerHTML = `
      <div class="offers-head">
        <div>
          <span class="offers-kicker">Полезные предложения</span>
          <h2>Банки и брокеры для ваших целей</h2>
        </div>
        <span class="offers-mark">Реклама</span>
      </div>
      <div class="offers-grid">
        ${offers
          .map(
            (offer) => `
          <a class="offer-card" href="${esc(offer.url)}" target="_blank" rel="sponsored noopener noreferrer">
            <span class="offer-tag">${esc(offer.tag || "Предложение")}</span>
            <strong>${esc(offer.title)}</strong>
            <p>${esc(offer.subtitle || "")}</p>
            <span class="offer-link">Перейти <span aria-hidden="true">→</span></span>
          </a>`,
          )
          .join("")}
      </div>
      <p class="offers-disclosure">${esc(state.monetization?.disclosure || "")}</p>
    `;
  }

  // -------------------------------------------------------------------
  // Загрузка
  // -------------------------------------------------------------------
  async function refreshAll() {
    try {
      if (!state.catalog) {
        state.catalog = await api("/api/v2/billing/catalog");
      }
      if (!state.monetization) {
        state.monetization = await api("/api/v2/monetization");
      }
      await refreshStatus();
      renderAll();
      renderAds();
      renderOffers();
    } catch (_) {
      const grid = $("billingPlans");
      if (grid && !grid.innerHTML.trim()) {
        grid.innerHTML = `<div class="billing-empty">Не удалось загрузить тарифы. Проверьте соединение.</div>`;
      }
    }
  }

  function bind() {
    document.addEventListener("click", (event) => {
      const trigger = event.target.closest("[data-billing-open]");
      if (!trigger) return;
      event.preventDefault();
      openModal(trigger.dataset.billingOpen || "premium");
    });
    $("billingClose")?.addEventListener("click", closeModal);
    $("billingBackdrop")?.addEventListener("click", closeModal);
    document.querySelectorAll("[data-billing-tab]").forEach((tab) => {
      tab.addEventListener("click", () => {
        state.tab = tab.dataset.billingTab;
        renderAll();
      });
    });
    $("billingAuthForm")?.addEventListener("submit", submitAuth);
    $("billingRegisterBtn")?.addEventListener("click", () => {
      state.authMode = state.authMode === "register" ? "login" : "register";
      renderAuth();
      $("billingEmail")?.focus();
    });
    document.addEventListener("keydown", (event) => {
      if (!state.open) return;
      if (event.key === "Escape") {
        event.preventDefault();
        closeModal();
      } else if (event.key === "Tab") {
        trapFocus(event);
      }
    });
    window.addEventListener("finhell:tokens", (event) => {
      const status = event.detail;
      if (!status) return;
      state.status = {
        ...(state.status || {}),
        tokens: Number(status.tokens) || 0,
        premium: !!status.premium,
        premium_until: status.premium_until || null,
        premium_days_left: Number(status.premium_days_left) || 0,
        calculation_cost: Number(status.calculation_cost) || 1,
        effective_calculation_cost:
          status.effective_calculation_cost ?? status.calculation_cost ?? 1,
      };
      renderAll();
      renderAds();
      renderOffers();
    });
    window.addEventListener("finhell:auth", () => refreshAll());
    window.addEventListener("storage", (event) => {
      if (event.key === AUTH_KEY) refreshAll();
    });
  }

  function init() {
    injectMarkup();
    bind();
    handleReturn();
    refreshAll();
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }

  window.FinhellBilling = {
    open: openModal,
    refresh: refreshAll,
    isPremium: () => !!state.status?.premium,
  };
})();
