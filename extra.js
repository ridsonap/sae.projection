// EN / ID language switch, adapted from the fastsae site.
// English pages: index.html and articles/<name>.html. Indonesian pages:
// articles/id/beranda.html (home) and articles/id/<name>.html.
(function() {
  var KEY = 'saeproj_lang';
  var ID_PAGES = ['ma_projection', 'case-study'];
  var ART = 'ul[aria-labelledby="dropdown-articles"] a.dropdown-item';
  function art(name) { return ART + '[href$="/' + name + '.html"]'; }

  var I18N = {
    nav: [
      { sel: '#navbar a.nav-link[href$="ma_projection.html"]', en: 'Get Started', id: 'Mulai' },
      { sel: '#dropdown-articles', en: 'Articles', id: 'Artikel' },
      { sel: '#navbar a.nav-link[href$="reference/index.html"]', en: 'Reference', id: 'Referensi' },
      { sel: '#navbar a.nav-link[href$="news/index.html"]', en: 'Changelog', id: 'Riwayat Perubahan' },
      { sel: art('ma_projection'), en: 'Getting Started with sae.projection', id: 'Memulai sae.projection' },
      { sel: art('case-study'), en: 'Case Study: Kabupaten Expenditure from Two Surveys', id: 'Studi Kasus: Pengeluaran Kabupaten dari Dua Survei' }
    ],
    referenceGroups: {
      'Projection Estimators': 'Penduga Proyeksi',
      'Full-Information Estimator': 'Penduga dengan Informasi Penuh',
      'Example Datasets': 'Dataset Contoh'
    },
    referenceDescs: {
      'Model-assisted projection estimator of Kim & Rao (2012) with any working model': 'Penduga proyeksi berbantuan model (Kim & Rao, 2012) dengan model kerja apa pun',
      'Optimal estimator of Kim & Rao (2012, Section 4) for totals, large domains and benchmarking': 'Penduga optimal Kim & Rao (2012, Bagian 4) untuk total, domain besar, dan pembanding',
      'Survey datasets used in the examples': 'Data survei yang dipakai dalam contoh'
    },
    sidebar: {
      'Links': 'Tautan',
      'License': 'Lisensi',
      'Citation': 'Sitasi',
      'Developers': 'Pengembang',
      'Dev status': 'Status pengembangan',
      'On this page': 'Di halaman ini'
    },
    theme: { light: ['Light', 'Terang'], dark: ['Dark', 'Gelap'], auto: ['Auto', 'Otomatis'] }
  };

  function savedLang() {
    try { return localStorage.getItem(KEY) || 'en'; } catch (e) { return 'en'; }
  }

  function siteRoot() {
    var scripts = document.getElementsByTagName('script');
    for (var i = 0; i < scripts.length; i++) {
      var src = scripts[i].getAttribute('src') || '';
      if (/(^|\/)extra\.js(\?|$)/.test(src)) return new URL(src, document.baseURI).href.replace(/extra\.js.*$/, '');
    }
    return null;
  }

  function relPath(href, root) {
    var abs = new URL(href, document.baseURI).href.split('#')[0].split('?')[0];
    return abs.indexOf(root) === 0 ? abs.slice(root.length).replace(/\/$/, '') : null;
  }

  // {home: true} or {article: name}, with id = whether the page is Indonesian
  function pageOf(rel) {
    if (rel === null) return null;
    if (rel === '' || rel === 'index.html') return { home: true, id: false };
    var m = rel.match(/^articles\/(id\/)?([A-Za-z0-9_-]+)\.html$/);
    if (!m) return null;
    if (m[1] && m[2] === 'beranda') return { home: true, id: true };
    if (ID_PAGES.indexOf(m[2]) < 0) return null;
    return { article: m[2], id: !!m[1] };
  }

  function pageUrl(root, target, lang) {
    if (target.home) return root + (lang === 'id' ? 'articles/id/beranda.html' : 'index.html');
    return root + 'articles/' + (lang === 'id' ? 'id/' : '') + target.article + '.html';
  }

  // In ID mode the navigation points to the Indonesian version of each page
  function rewriteLinks(lang, root) {
    document.querySelectorAll('#navbar a[href], a.navbar-brand[href]').forEach(function(a) {
      var raw = a.getAttribute('data-orig-href');
      if (raw === null) { raw = a.getAttribute('href'); a.setAttribute('data-orig-href', raw); }
      var target = pageOf(relPath(raw, root));
      if (target) a.setAttribute('href', new URL(pageUrl(root, target, lang), document.baseURI).href);
    });
  }

  function setText(el, text) {
    for (var i = el.childNodes.length - 1; i >= 0; i--) {
      var n = el.childNodes[i];
      if (n.nodeType === 3 && n.textContent.trim() !== '') { n.textContent = ' ' + text; return; }
    }
    el.textContent = text;
  }

  function translate(selector, dict, isId) {
    document.querySelectorAll(selector).forEach(function(el) {
      if (!el.dataset.origText) el.dataset.origText = el.textContent.trim();
      var orig = el.dataset.origText;
      if (dict[orig]) el.textContent = isId ? dict[orig] : orig;
    });
  }

  function applyLanguage(lang) {
    var isId = lang === 'id';
    document.documentElement.setAttribute('data-lang', lang);
    document.documentElement.setAttribute('lang', lang);
    try { localStorage.setItem(KEY, lang); } catch (e) {}
    var root = siteRoot();
    if (root) rewriteLinks(lang, root);

    var curLabel = document.getElementById('lang-current-label');
    if (curLabel) curLabel.textContent = lang.toUpperCase();
    document.querySelectorAll('.lang-select-btn').forEach(function(btn) {
      var on = btn.getAttribute('data-lang-val') === lang;
      btn.classList.toggle('active', on);
      if (on) btn.setAttribute('aria-current', 'true'); else btn.removeAttribute('aria-current');
    });

    I18N.nav.forEach(function(item) {
      document.querySelectorAll(item.sel).forEach(function(el) { el.textContent = isId ? item.id : item.en; });
    });
    Object.keys(I18N.theme).forEach(function(k) {
      var b = document.querySelector('button.dropdown-item[data-bs-theme-value="' + k + '"]');
      if (b) setText(b, I18N.theme[k][isId ? 1 : 0]);
    });

    var searchInput = document.getElementById('search-input');
    if (searchInput) {
      searchInput.setAttribute('placeholder', isId ? 'Cari fungsi / topik...' : 'Search for');
      searchInput.setAttribute('aria-label', isId ? 'Cari di situs' : 'Search site');
    }

    translate('.section.level2 h2, .pkgdown-ref-index h2', I18N.referenceGroups, isId);
    translate('.section.level2 p, .pkgdown-ref-index p', I18N.referenceDescs, isId);
    translate('aside h2, .col-md-3 h2, nav#toc h2', I18N.sidebar, isId);

    document.querySelectorAll('main small.dont-index, footer p').forEach(function(p) {
      if (!p.dataset.origHtml) p.dataset.origHtml = p.innerHTML;
      p.innerHTML = !isId ? p.dataset.origHtml : p.dataset.origHtml
        .replace(/^(\s*)Source:/, '$1Sumber:')
        .replace(/Developed by/g, 'Dikembangkan oleh')
        .replace(/Site built with/g, 'Situs dibuat dengan');
    });
  }

  // Choosing a language on a page with a counterpart opens the counterpart
  function switchLanguage(lang) {
    var root = siteRoot();
    var cur = root ? pageOf(relPath(window.location.href, root)) : null;
    if (cur && cur.id !== (lang === 'id')) {
      try { localStorage.setItem(KEY, lang); } catch (e) {}
      window.location.href = pageUrl(root, cur, lang) + window.location.hash;
      return;
    }
    applyLanguage(lang);
  }

  function initLangSwitch() {
    var root = siteRoot();
    var page = root ? pageOf(relPath(window.location.href, root)) : null;
    var activeLang = savedLang();
    if (page && page.id) activeLang = 'id';
    // Saved preference is Indonesian and this English page has a translation
    if (page && !page.id && activeLang === 'id') {
      window.location.replace(pageUrl(root, page, 'id'));
      return;
    }

    if (!document.getElementById('dropdown-langswitch')) {
      var lightswitchBtn = document.getElementById('dropdown-lightswitch');
      var lightswitchLi = lightswitchBtn ? lightswitchBtn.closest('li') : null;
      var rightNav = document.querySelector('#navbar ul.navbar-nav:not(.me-auto)') ||
                     document.querySelectorAll('#navbar ul.navbar-nav')[1];
      var langLi = document.createElement('li');
      langLi.className = 'nav-item dropdown lang-switch-item';
      langLi.innerHTML =
        '<button class="nav-link dropdown-toggle" type="button" id="dropdown-langswitch" data-bs-toggle="dropdown" aria-expanded="false" aria-label="Language / Bahasa" title="Language / Bahasa">' +
          '<span class="fa fa-globe" aria-hidden="true"></span> <span id="lang-current-label">' + activeLang.toUpperCase() + '</span>' +
        '</button>' +
        '<ul class="dropdown-menu dropdown-menu-end" aria-labelledby="dropdown-langswitch">' +
          '<li><button class="dropdown-item lang-select-btn" type="button" data-lang-val="en" lang="en">English (EN)</button></li>' +
          '<li><button class="dropdown-item lang-select-btn" type="button" data-lang-val="id" lang="id">Bahasa Indonesia (ID)</button></li>' +
        '</ul>';

      if (lightswitchLi && lightswitchLi.parentNode) {
        lightswitchLi.parentNode.insertBefore(langLi, lightswitchLi);
      } else if (rightNav) {
        rightNav.appendChild(langLi);
      }

      langLi.querySelectorAll('.lang-select-btn').forEach(function(btn) {
        btn.addEventListener('click', function(e) {
          e.preventDefault();
          switchLanguage(this.getAttribute('data-lang-val'));
          try {
            var dropdownEl = document.getElementById('dropdown-langswitch');
            if (window.bootstrap && bootstrap.Dropdown) {
              (bootstrap.Dropdown.getInstance(dropdownEl) || new bootstrap.Dropdown(dropdownEl)).hide();
            }
          } catch (err) {}
        });
      });
    }

    applyLanguage(activeLang);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initLangSwitch);
  } else {
    initLangSwitch();
  }
})();
