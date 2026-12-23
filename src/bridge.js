// Most powiadomień: tylko czyta komunikaty, niczego nie zmienia na stronie.
(() => {
  'use strict';
  if (window.__tvw) return;
  const post = (m) => { try { window.webkit.messageHandlers.tvw.postMessage(m); } catch (_) {} };
  const recent = [];           // ostatnie alerty, żeby nie pokazać tego samego dwa razy
  const shown = new Map();     // powiadomienia strony czekające na kliknięcie
  let seq = 0;

  const symbolName = (s) => {
    try {
      if (typeof s === 'string' && s.startsWith('=')) s = JSON.parse(s.slice(1));
      for (let i = 0; i < 4 && s && typeof s === 'object'; i++) s = s.symbol;
    } catch (_) {}
    return typeof s === 'string' ? s.split(':').pop() : '';
  };
  const text = (v) => (typeof v === 'string' ? v.trim() : '');

  const findFired = (v, depth) => {
    if (typeof v === 'string' && v.includes('alert_fired') && /^\s*[[{]/.test(v)) { try { v = JSON.parse(v); } catch (_) { return null; } }
    if (!v || typeof v !== 'object' || depth > 5) return null;
    if (v.m === 'alert_fired') return v.p;
    for (const k of Object.keys(v)) { const r = findFired(v[k], depth + 1); if (r) return r; }
    return null;
  };

  const onPush = (data) => {
    if (typeof data !== 'string' || !data.includes('alert_fired')) return;
    let p = findFired(data, 0);
    if (!p) return;
    if (typeof p === 'string') { try { p = JSON.parse(p); } catch (_) { return; } }
    for (const f of Array.isArray(p) ? p : [p]) {
      if (!f || typeof f !== 'object') continue;
      const sound = f.sound_file ?? f.soundFile;
      const popup = f.popup;
      if (f.mute_reason || f.muteReason) continue;
      if (popup === false && !sound) continue;   // tak samo robi strona
      const name = text(f.name), description = text(f.description), message = text(f.message);
      const symbol = symbolName(f.symbol);
      recent.push({ t: Date.now(), symbol, texts: [name, description, message].filter(Boolean) });
      if (recent.length > 30) recent.shift();
      post({ type: 'alert', id: String(f.fire_id ?? f.fireId ?? ''), symbol,
             name: name || description, message, pageSound: !!sound });
    }
  };

  const isPush = (u) => { try { return new URL(u, location.href).hostname.endsWith('pushstream.tradingview.com'); } catch (_) { return false; } };
  const hook = (key) => {
    const Native = window[key];
    if (!Native) return;
    window[key] = new Proxy(Native, {
      construct(T, args, NT) {
        const o = Reflect.construct(T, args, NT);
        if (isPush(args[0])) { api.push++; o.addEventListener('message', (e) => { try { onPush(e.data); } catch (_) {} }); }
        return o;
      },
    });
  };

  class TVNotification extends EventTarget {
    constructor(title, o = {}) {
      super();
      this.title = String(title); this.body = String(o.body ?? ''); this.icon = String(o.icon ?? '');
      this.tag = String(o.tag ?? ''); this.data = o.data ?? null; this.silent = !!o.silent;
      this.onclick = this.onclose = this.onshow = this.onerror = null;
      const id = 'n' + (++seq);
      const start = this.body.split('\n')[0].replace(/\.\.\.$/, '').trim();
      const dup = recent.some((r) => Date.now() - r.t < 10000 &&
        ((start && r.texts.some((x) => x.startsWith(start))) || (r.symbol && this.title.includes(r.symbol))));
      if (!dup) {
        shown.set(id, this);
        if (shown.size > 50) shown.delete(shown.keys().next().value);
        post({ type: 'notification', id, title: this.title, body: this.body, silent: this.silent });
      }
      setTimeout(() => this._fire('show'), 0);
    }
    _fire(n) { const e = new Event(n); try { this['on' + n]?.(e); } catch (_) {} this.dispatchEvent(e); }
    close() { this._fire('close'); }
    static get permission() { return 'granted'; }
    static get maxActions() { return 0; }
    static requestPermission(cb) { post({ type: 'permission' }); if (typeof cb === 'function') cb('granted'); return Promise.resolve('granted'); }
  }

  // Symbol wykresu: potrzebny do łączenia kart.
  const chart = () => { try { return window.TradingViewApi?.activeChart?.(); } catch (_) { return null; } };
  let symbol = null;
  const api = {
    push: 0,
    click(id) { shown.get(id)?._fire('click'); },
    symbol() { try { return chart()?.symbol() ?? null; } catch (_) { return null; } },
    setSymbol(s) { if (this.symbol() === s) return; symbol = s; try { chart()?.setSymbol(s); } catch (_) {} },
  };
  setInterval(() => {
    const now = api.symbol();
    if (!now || now === symbol) return;
    const first = symbol === null;
    symbol = now;
    if (!first) post({ type: 'symbol', symbol: now });
  }, 700);

  // Logo symbolu do karty
  let logo = '';
  setInterval(() => {
    const i = document.querySelector('[data-qa-id="legend-logo-wrapper"] img[src*="symbol-logo"]');
    const src = i ? i.currentSrc || i.src : '';
    if (src !== logo) { logo = src; post({ type: 'logo', url: src }); }
  }, 1500);

  // Czy konto jest zalogowane i czy wykres jest już narysowany
  addEventListener('DOMContentLoaded', () => {
    const c = document.documentElement.classList;
    if (c.contains('is-authenticated')) post({ type: 'auth', ok: true });
    else if (c.contains('is-not-authenticated')) post({ type: 'auth', ok: false });
    // Bez dymka Google (zasłania logo) i bez „gumowego” przewijania jak w przeglądarce.
    const css = document.createElement('style');
    css.textContent = '#credential_picker_container,#credential_picker_iframe{display:none!important}html,body{overscroll-behavior:none}';
    document.head.append(css);
    const t0 = Date.now();
    const t = setInterval(() => {
      const isChart = location.pathname.startsWith('/chart/');
      const legend = document.querySelector('[data-qa-id="legend-logo-wrapper"]')?.closest('[data-name="legend-source-item"],[class*="legend"]')?.parentElement?.innerText ?? '∅';
      const drawn = document.querySelectorAll('canvas').length > 4 && !/[∅Ø]/.test(legend);
      if (!isChart || drawn || Date.now() - t0 > 9000) { clearInterval(t); post({ type: 'ready' }); }
    }, 120);
  });
  Object.defineProperty(window, '__tvw', { value: api });
  Object.defineProperty(window, 'Notification', { value: TVNotification, configurable: true, writable: true });
  hook('WebSocket');
  hook('EventSource');
})();
