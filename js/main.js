/* ================================================================
   BROOKFIELD COUNCIL — MAIN JAVASCRIPT
   Intentional WCAG failures for accessibility audit training
================================================================ */
(function () {
  'use strict';

  /* ── SLICK CAROUSEL ─────────────────────────────────────────── */
  $(document).ready(function () {
    $('.news-carousel').slick({
      dots: true, infinite: true, speed: 480,
      slidesToShow: 1, slidesToScroll: 1,
      autoplay: true, autoplaySpeed: 5200,
      pauseOnHover: true, arrows: true, accessibility: true
    });
  });

  /* ================================================================
     NAVIGATION — Chevron click opens submenu
     FAILURES:
     ① Chevrons are opacity:0 / pointer-events:none until CSS hover
        shows them — keyboard users can never Tab to them
     ② tabindex="-1" on every chevron in HTML
     ③ No aria-expanded / aria-haspopup on nav-link or chevron
     ④ Keyboard trap inside every submenu (see below)
     ⑤ "Media" chevron close → focus dumped to footer trap anchor
  ================================================================ */
  document.querySelectorAll('.chev').forEach(function (btn) {
    btn.addEventListener('click', function (e) {
      e.preventDefault();
      e.stopPropagation();
      var item = btn.closest('.nav-item');
      var sub  = item.querySelector('.submenu');
      if (!sub) return;
      var opening = !sub.classList.contains('open');

      // Close all
      document.querySelectorAll('.submenu.open').forEach(function (s) {
        s.classList.remove('open');
        s.closest('.nav-item').querySelector('.chev').classList.remove('open');
      });

      if (opening) {
        sub.classList.add('open');
        btn.classList.add('open');
        // ⚠️ FAIL: no aria-expanded update, focus not moved into submenu
      } else {
        // ⚠️ FAIL: "Media" menu — send focus to footer on close
        if (item.classList.contains('trap-item')) {
          var trap = document.getElementById('ft-trap');
          if (trap) {
            setTimeout(function () {
              trap.setAttribute('tabindex', '-1');
              trap.focus();
              // ⚠️ FAIL: no aria-live announcement of where focus went
            }, 40);
          }
        }
      }
    });
  });

  // Close on outside click
  document.addEventListener('click', function (e) {
    if (!e.target.closest('.nav-item')) {
      document.querySelectorAll('.submenu.open').forEach(function (s) {
        s.classList.remove('open');
        s.closest('.nav-item').querySelector('.chev').classList.remove('open');
      });
    }
  });

  /* ================================================================
     KEYBOARD TRAP — inside every submenu
     FAIL 2.1.2:
     ① Escape key is explicitly preventDefault()'d — does nothing
     ② Tab at last link → wraps to first (closed loop)
     ③ Shift+Tab at first link → wraps to last (closed loop)
     There is no exit path for keyboard / screen reader users
  ================================================================ */
  document.querySelectorAll('.submenu a').forEach(function (link) {
    link.addEventListener('keydown', function (e) {

      /* ⚠️ FAIL: Escape blocked */
      if (e.key === 'Escape') {
        e.preventDefault();
        e.stopPropagation();
        return; // intentionally do nothing
      }

      var sub   = link.closest('.submenu');
      var links = Array.from(sub.querySelectorAll('a'));
      var idx   = links.indexOf(link);

      /* ⚠️ FAIL: Tab wraps inside submenu */
      if (e.key === 'Tab' && !e.shiftKey && idx === links.length - 1) {
        e.preventDefault();
        links[0].focus();
      }
      /* ⚠️ FAIL: Shift+Tab wraps inside submenu */
      if (e.key === 'Tab' && e.shiftKey && idx === 0) {
        e.preventDefault();
        links[links.length - 1].focus();
      }
    });
  });

  /* ================================================================
     DRAG AND DROP — mouse only
     FAIL 2.1.1: no keyboard events, no alternative, no aria-grabbed
  ================================================================ */
  var dl = document.getElementById('drag-list');
  if (dl) {
    var dragging = null;
    dl.addEventListener('dragstart', function (e) {
      dragging = e.target.closest('.drag-item');
      if (dragging) { dragging.classList.add('dragging'); e.dataTransfer.effectAllowed = 'move'; }
    });
    dl.addEventListener('dragend', function () {
      if (dragging) dragging.classList.remove('dragging');
      dl.querySelectorAll('.drag-item').forEach(function (i) { i.classList.remove('over'); });
      dragging = null;
    });
    dl.addEventListener('dragover', function (e) {
      e.preventDefault();
      var t = e.target.closest('.drag-item');
      if (t && t !== dragging) {
        dl.querySelectorAll('.drag-item').forEach(function (i) { i.classList.remove('over'); });
        t.classList.add('over');
        var r = t.getBoundingClientRect();
        dl.insertBefore(dragging, e.clientY < r.top + r.height / 2 ? t : t.nextSibling);
      }
    });
    // ⚠️ FAIL: zero keyboard handlers — keyboard users cannot reorder
  }

  /* ================================================================
     SOCIAL FEED — infinite scroll
  ================================================================ */
  var feed = document.getElementById('social-feed');
  var pc = 0;
  var plats = [
    { n: 'Twitter / X', i: '🐦', c: 'tw', h: '@BrookfieldCouncil' },
    { n: 'Facebook',    i: '📘', c: 'fb', h: 'Brookfield Council' },
    { n: 'Instagram',   i: '📷', c: 'ig', h: '@BrookfieldGov' }
  ];
  var posts = [
    { t: '🌿 Brookfield Nature Reserve Phase 2 now OPEN — 3.4 new miles of paved trail connecting the Meadows to the Botanical Gardens. #BrookfieldCouncil', lk: 287, sh: 74, tm: '3m ago' },
    { t: '📢 REMINDER: Full Council meets Thursday 7 PM in the Chamber. Public question time starts at 7:20 PM. Agenda: brookfield.gov/council', lk: 42, sh: 18, tm: '20m ago' },
    { t: '🚧 Oak Street fully re-opened after burst main repairs. Thank you for bearing with us through the disruption. #Infrastructure', lk: 142, sh: 37, tm: '1h ago' },
    { t: '☀️ Free Summer Holiday Meals at 22 sites from 9 June. Open to all children under 18 — no booking needed. Details: brookfield.gov/meals', lk: 254, sh: 158, tm: '2h ago' },
    { t: '🏆 Congratulations to Housing Officer Priya Mehta — named Public Servant of the Year 2025 by the National Housing Federation! 👏', lk: 812, sh: 196, tm: '3h ago' },
    { t: '📋 2025–26 Council Budget passed. Key wins: 20% uplift for mental health, 35 extra library hours per week, council tax frozen for the second year.', lk: 498, sh: 144, tm: '4h ago' },
    { t: '🌱 98% of waste diverted from landfill at Brookfield Festival — a new record. Our composting partnership is working. #GreenBrookfield', lk: 405, sh: 112, tm: '5h ago' },
    { t: '⚠️ STORM WARNING until 10 PM. Council crews on standby. Report flooding via the app or call 0800-BFC-HELP. Stay safe.', lk: 193, sh: 287, tm: '6h ago' },
    { t: '📚 Digital library borrowing hit 1.1 million titles last year — a record. All free with your library card. Apply online or at any branch.', lk: 344, sh: 82, tm: '7h ago' },
    { t: '🗳️ Electoral register update deadline is 15 October. Check or update your entry at brookfield.gov/vote — takes under 2 minutes.', lk: 178, sh: 231, tm: '8h ago' }
  ];

  function mkPost(d, pi) {
    var p = plats[pi % plats.length];
    var a = document.createElement('article');
    a.className = 's-post';
    a.innerHTML = '<div class="s-hdr"><div class="s-av ' + p.c + '" aria-hidden="true">' + p.i + '</div>' +
      '<div><div class="s-handle">' + p.h + '</div><div class="s-plat">' + p.n + '</div></div>' +
      '<div class="s-time">' + d.tm + '</div></div>' +
      '<div class="s-body">' + d.t + '</div>' +
      '<div class="s-acts"><button class="s-btn" aria-label="Like, ' + d.lk + '">♥ ' + d.lk + '</button>' +
      '<button class="s-btn" aria-label="Share, ' + d.sh + '">↗ ' + d.sh + '</button>' +
      '<button class="s-btn">View post</button></div>';
    return a;
  }

  function loadPosts(n) {
    for (var i = 0; i < n; i++) {
      feed.appendChild(mkPost(posts[pc % posts.length], pc));
      pc++;
    }
  }

  if (feed) {
    loadPosts(5);
    feed.addEventListener('scroll', function () {
      if (feed.scrollHeight - feed.scrollTop - feed.clientHeight < 80) {
        var ld = document.createElement('div');
        ld.style.cssText = 'text-align:center;padding:10px;font-size:.8rem;color:#999;';
        ld.textContent = 'Loading…';
        feed.appendChild(ld);
        setTimeout(function () { ld.remove(); loadPosts(3); }, 800);
      }
    });
  }

  /* ================================================================
     BACK TO TOP
     FAIL 2.4.3: window.scrollTo() is visual only.
     Focus does NOT move to top of page.
     Screen reader user's focus stays on the button.
  ================================================================ */
  var btt = document.getElementById('btt-btn');
  if (btt) {
    btt.addEventListener('click', function (e) {
      e.preventDefault();
      window.scrollTo({ top: 0, behavior: 'smooth' });
      // ⚠️ FAIL: no document.querySelector('h1').focus() or equivalent
    });
  }

  /* ── NEWS TICKER ────────────────────────────────────────────── */
  var ticker = document.getElementById('ticker');
  if (ticker) {
    var items = [
      'Council offices closed 26 May — Bank Holiday',
      'Oak Street bridge: expect delays from 3 June',
      'Free Summer Meals launch 9 June — 22 sites',
      'Council tax: appeals deadline 30 June',
      'Mental Health Co-Response service launches 1 June'
    ];
    var ti = 0;
    ticker.textContent = items[0]; ti = 1;
    ticker.style.transition = 'opacity .4s';
    setInterval(function () {
      ticker.style.opacity = '0';
      setTimeout(function () {
        ticker.textContent = items[ti % items.length];
        ticker.style.opacity = '1';
        ti++;
      }, 420);
    }, 4800);
  }

  /* ── POLL BARS ──────────────────────────────────────────────── */
  document.querySelectorAll('.poll-f').forEach(function (b) {
    var w = b.getAttribute('data-w') || '0';
    setTimeout(function () { b.style.width = w; }, 400);
  });

})();
