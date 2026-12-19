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
})();

// Spielprofil: Bannerfarben aus data-Attributen (CSP erlaubt keine Inline-Styles)
document.querySelectorAll('.gp-banner').forEach(function (el) {
  if (el.dataset.c1) el.style.setProperty('--c1', el.dataset.c1);
  if (el.dataset.c2) el.style.setProperty('--c2', el.dataset.c2);
});
