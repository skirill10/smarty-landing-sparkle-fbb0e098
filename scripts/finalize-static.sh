#!/usr/bin/env bash
set -euo pipefail
[[ "${STATIC_EXPORT:-0}" == 1 ]] || exit 0
out=dist/client
mkdir -p "$out/early-access"
# Restore standalone documents after the SPA crawler has finished.
cp public/early-access/index.html "$out/early-access/index.html"
cp public/google1fed4704d7a37da6.html "$out/"
grep -q 'mauticform_smartytelfreeearlybetaaccess' "$out/early-access/index.html"
cat > "$out/site-analytics.js" <<'JS'
(() => {
  if (location.hostname !== 'smarty.tel' || window.smartytelAnalytics) return;
  window.smartytelAnalytics = true;
  const id = 'G-5J40EDV9W3';
  const key = 'smarty.analytics.v1';
  let choice = null;
  try { choice = localStorage.getItem(key); } catch {}
  let started = false, previous = '', sent = false;
  const clean = () => location.origin + location.pathname;
  const tag = function () { window.dataLayer.push(arguments); };
  function event(name) {
    if (started && choice === 'yes') tag('event', name, {page_location: clean(), page_title: location.pathname});
  }
  function view() {
    if (choice !== 'yes' || !started || previous === clean()) return;
    previous = clean();
    event('page_view');
  }
  function start() {
    if (started || choice !== 'yes') return;
    started = true;
    window.dataLayer = window.dataLayer || [];
    tag('consent', 'default', {analytics_storage:'granted', ad_storage:'denied', ad_user_data:'denied', ad_personalization:'denied'});
    tag('js', new Date());
    tag('config', id, {send_page_view:false, allow_google_signals:false, allow_ad_personalization_signals:false, page_location:clean(), page_referrer:document.referrer.split(/[?#]/)[0]});
    const script = document.createElement('script');
    script.async = true;
    script.src = 'https://www.googletagmanager.com/gtag/js?id=' + id;
    document.head.append(script);
    view();
    setInterval(view, 1000);
  }
  const panel = document.createElement('aside');
  panel.setAttribute('aria-label','Analytics preferences');
  panel.style.cssText = 'position:fixed;bottom:12px;left:12px;z-index:2147483640;background:white;color:#142241;border:1px solid #bbb;border-radius:12px;max-width:min(360px,92vw);font:14px/1.45 system-ui;box-shadow:0 3px 14px #0002';
  function button(label, fn) {
    const el = document.createElement('button');
    el.type = 'button'; el.textContent = label; el.onclick = fn;
    el.style.cssText = 'font:inherit;background:#edf2fa;color:#142241;border:0;border-radius:8px;margin:4px;padding:7px 10px;cursor:pointer';
    panel.append(el);
  }
  function choose(value) {
    choice = value;
    try { localStorage.setItem(key, value); } catch {}
    if (value === 'no' && started) {
      window['ga-disable-' + id] = true;
      tag('consent','update',{analytics_storage:'denied'});
      for (const name of ['_ga', '_ga_' + id.slice(2)]) {
        document.cookie = name + '=; Max-Age=0; Path=/';
        document.cookie = name + '=; Max-Age=0; Path=/; Domain=smarty.tel';
      }
      location.reload(); return;
    }
    start(); render(false);
  }
  function render(open) {
    panel.replaceChildren();
    if (!open) { button('Cookie settings', () => render(true)); return; }
    const copy = document.createElement('p');
    copy.style.cssText = 'margin:12px;color:inherit;font:inherit';
    copy.textContent = 'Allow Google Analytics cookies to measure page visits and beta signups? Google receives usage data. Optional. Change your choice anytime in Cookie settings.';
    panel.append(copy);
    button('Decline', () => choose('no'));
    button('Allow analytics', () => choose('yes'));
  }
  document.body.append(panel);
  render(choice !== 'yes' && choice !== 'no'); start();
  document.addEventListener('click', e => {
    const a = e.target.closest?.('a[href]');
    if (a && a.origin === location.origin && ['/early-access','/early-access/'].includes(a.pathname)) event('beta_cta_click');
  }, true);
  const message = document.getElementById('mauticform_smartytelfreeearlybetaaccess_message');
  if (message) new MutationObserver(() => {
    if (!sent && message.textContent.trim()) { sent = true; event('generate_lead'); }
  }).observe(message,{childList:true,subtree:true,characterData:true});
})();
JS
node --check "$out/site-analytics.js"
# Include the opt-in loader on standalone and prerendered pages only.
find "$out" -type f -name index.html -exec sed -i 's|</head>|<script defer src="/site-analytics.js"></script></head>|' {} +
grep -q 'site-analytics.js' "$out/index.html"
grep -q 'site-analytics.js' "$out/early-access/index.html"
