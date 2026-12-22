// Countdown, Mobil-Menü und "Alle markieren" in der Verwaltung.
(function () {
  function pad(n) { return n < 10 ? '0' + n : String(n); }

  document.querySelectorAll('.countdown[data-target]').forEach(function (el) {
    var target = parseInt(el.getAttribute('data-target'), 10);
    var parts = {};
    el.querySelectorAll('[data-unit]').forEach(function (s) { parts[s.getAttribute('data-unit')] = s; });
    var reloaded = false;
    function tick() {
      var left = Math.max(0, Math.floor((target - Date.now()) / 1000));
      parts.d.textContent = Math.floor(left / 86400);
      parts.h.textContent = pad(Math.floor(left % 86400 / 3600));
      parts.m.textContent = pad(Math.floor(left % 3600 / 60));
      parts.s.textContent = pad(left % 60);
      if (left === 0 && !reloaded) {
        reloaded = true;
        // Seite neu laden, damit der Download-Knopf erscheint (kleine zufällige Verzögerung gegen Ansturm).
        setTimeout(function () { location.reload(); }, 1500 + Math.random() * 6000);
      }
    }
    tick();
    setInterval(tick, 1000);
  });

  var toggle = document.querySelector('.menu-toggle');
  var nav = document.querySelector('.nav');
  if (toggle && nav) {
    toggle.addEventListener('click', function () {
      var open = nav.classList.toggle('open');
      toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    nav.querySelectorAll('a').forEach(function (a) { a.addEventListener('click', function () { nav.classList.remove('open'); }); });
  }

  var all = document.querySelector('[data-check-all]');
  if (all) {
    all.addEventListener('change', function () {
      document.querySelectorAll('input[name="ids[]"]').forEach(function (c) { c.checked = all.checked; });
    });
  }

  // Verwaltung > Feedback: nur die Felder zeigen, die zur gewählten Belohnung passen
  document.querySelectorAll('.fb-reward').forEach(function (form) {
    var kind = form.querySelector('[data-reward-kind]');
    if (!kind) { return; }
    var item = form.querySelector('select[name="reward_item"]');
    function upd() {
      var k = kind.value;
      form.querySelectorAll('[data-show]').forEach(function (el) {
        el.hidden = el.getAttribute('data-show').split(' ').indexOf(k) < 0;
      });
      item.querySelectorAll('optgroup').forEach(function (g) {
        var on = g.getAttribute('data-kind') === k;
        g.hidden = !on;
        g.disabled = !on;
      });
      var sel = item.options[item.selectedIndex];
      if (sel && sel.parentNode.tagName === 'OPTGROUP' && sel.parentNode.disabled) { item.value = ''; }
    }
    kind.addEventListener('change', upd);
    upd();
  });
})();

// Spielprofil: Bannerfarben aus data-Attributen (CSP erlaubt keine Inline-Styles)
document.querySelectorAll('.gp-banner').forEach(function (el) {
  if (el.dataset.c1) el.style.setProperty('--c1', el.dataset.c1);
  if (el.dataset.c2) el.style.setProperty('--c2', el.dataset.c2);
});

// Twitch-Live-Hinweis: fragt nur unsere eigene Seite, die einmal pro Minute bei Twitch nachsieht.
(function () {
  var links = document.querySelectorAll('[data-live-link]');
  var plan = document.querySelector('[data-plan-link]');
  if (!links.length || !window.fetch) { return; }
  function check() {
    fetch('/live.php', { credentials: 'omit' }).then(function (r) { return r.json(); }).then(function (d) {
      links.forEach(function (a) {
        if (d.live && d.url) { a.href = d.url; a.hidden = false; } else { a.hidden = true; }
      });
      if (plan) {
        var p = d.plan;
        if (p && !d.live && d.url) {
          plan.href = d.url;
          plan.querySelector('[data-plan-head]').textContent = (p.started ? 'Gleich live auf Twitch: ' : 'Heute um ' + p.time + ' Uhr live auf Twitch: ') + p.title;
          plan.querySelector('[data-plan-info]').textContent = p.info || '';
          plan.hidden = false;
        } else {
          plan.hidden = true;
        }
      }
    }).catch(function () {});
  }
  check();
  setInterval(check, 60000);
})();
