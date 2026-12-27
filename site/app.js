/* Mallow marketing page — light scroll choreography, no dependencies. */
(() => {
  'use strict';

  const root = document.documentElement;
  const body = document.body;
  const nav = document.getElementById('site-nav');
  const night = document.getElementById('home-screen');
  const rail = document.getElementById('clock-rail');
  const clockText = document.getElementById('clock-text');
  const clockLabel = document.getElementById('clock-label');
  const popout = document.getElementById('popout');
  const nightPhone = document.querySelector('.night__phone');
  const phoneFeed = nightPhone ? nightPhone.querySelector('[data-feed-card]') : null;
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');

  const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
  const smoothstep = (t) => t * t * (3 - 2 * t);

  /* Keep the pop-out card's hidden state anchored over the feed card inside
     the smaller phone, whatever the viewport size. */
  function measurePopout() {
    if (!popout || !nightPhone || !phoneFeed) return;
    popout.style.setProperty('--pop-from-x', '0px');
    popout.style.setProperty('--pop-from-y', '0px');
    popout.style.setProperty('--pop-scale', '1');
    // Measure against the un-transformed final layout.
    const pop = popout.getBoundingClientRect();
    const src = phoneFeed.getBoundingClientRect();
    if (!pop.width || !src.width) return;
    const dx = src.left - pop.left;
    const dy = src.top - pop.top;
    const scale = src.width / pop.width;
    popout.style.setProperty('--pop-from-x', `${dx.toFixed(2)}px`);
    popout.style.setProperty('--pop-from-y', `${dy.toFixed(2)}px`);
    popout.style.setProperty('--pop-scale', scale.toFixed(4));
  }

  let ticking = false;

  function update() {
    ticking = false;
    const vh = window.innerHeight || 1;
    const y = window.scrollY || window.pageYOffset || 0;
    const nightTop = night.offsetTop;
    const nightHeight = night.offsetHeight || 1;
    const navH = nav.offsetHeight || 68;

    /* Background crossfade: night reaches the bottom of the viewport → fills it. */
    const fadeStart = nightTop - vh * 0.92;
    const fadeEnd = nightTop - navH;
    const nightProgress = reducedMotion.matches ? (y + vh * 0.5 >= nightTop ? 1 : 0) : clamp((y - fadeStart) / Math.max(1, fadeEnd - fadeStart), 0, 1);
    root.style.setProperty('--night', smoothstep(nightProgress).toFixed(4));
    body.classList.toggle('is-night', nightProgress > 0.5);

    /* Nav switches to cream as it passes over the dark section. */
    nav.classList.toggle('is-night', y + navH * 0.5 >= nightTop);

    /* Clock rail: visible while the night section owns the screen. */
    const railIn = y + vh * 0.55 >= nightTop && y + vh * 0.35 <= nightTop + nightHeight;
    rail.classList.toggle('is-visible', railIn);
    const railProgress = clamp((y + vh * 0.5 - nightTop) / Math.max(1, nightHeight - vh * 0.35), 0, 1);
    clockLabel.style.setProperty('--rail-pos', `${(8 + railProgress * 84).toFixed(2)}%`);

    let label = '4:12am';
    if (railProgress > 0.7) label = '4:42am';
    else if (railProgress > 0.38) label = '4:33am';
    if (clockText.textContent !== label) {
      clockText.textContent = label;
      clockLabel.classList.remove('is-ticking');
      // restart the tiny fade without forcing layout on every scroll frame
      void clockLabel.offsetWidth;
      clockLabel.classList.add('is-ticking');
    }

    /* Doodle piles drift very slightly against the scroll. */
    if (!reducedMotion.matches) {
      const heroRect = document.querySelector('.hero').getBoundingClientRect();
      const drift = clamp(-heroRect.top * 0.045, -18, 26);
      document.querySelectorAll('.pile').forEach((pile) => {
        const dir = pile.dataset.pile === 'left' ? 1 : -1;
        pile.style.setProperty('--pile-shift', `${(drift * dir).toFixed(2)}px`);
      });
    } else {
      document.querySelectorAll('.pile').forEach((pile) => pile.style.setProperty('--pile-shift', '0px'));
    }
  }

  function requestTick() {
    if (!ticking) {
      ticking = true;
      window.requestAnimationFrame(update);
    }
  }

  /* Pop-out: scale up from the phone card and slide left, once, 500ms ease-out. */
  let popObserver = null;
  function showPopout() {
    if (!popout) return;
    popout.classList.add('is-visible');
    night.classList.add('is-popped');
  }
  function setupPopout() {
    if (!popout) return;
    if (reducedMotion.matches) {
      showPopout();
      return;
    }
    measurePopout();
    if ('IntersectionObserver' in window) {
      popObserver = new IntersectionObserver((entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            showPopout();
            popObserver.disconnect();
          }
        });
      }, { threshold: 0.36 });
      popObserver.observe(document.querySelector('.night__visual'));
    } else {
      showPopout();
    }
  }

  function onMotionChange() {
    if (reducedMotion.matches && popout) {
      showPopout();
      if (popObserver) popObserver.disconnect();
    }
    update();
  }

  /* Small honest touches for links whose sections aren't part of this slice. */
  const toast = document.getElementById('toast');
  let toastTimer = 0;
  function showToast(message) {
    if (!toast) return;
    toast.textContent = message;
    toast.classList.add('is-visible');
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => toast.classList.remove('is-visible'), 3400);
  }
  document.querySelectorAll('[data-soon]').forEach((link) => {
    link.addEventListener('click', (event) => {
      event.preventDefault();
      showToast(`${link.dataset.soon} is not built yet. The home screen is the whole preview for now.`);
    });
  });
  document.querySelectorAll('[data-store]').forEach((link) => {
    link.addEventListener('click', (event) => {
      event.preventDefault();
      showToast('Mallow for iPhone is not listed yet. This is a preview of the app and its home screen.');
    });
  });

  /* Smooth in-page anchors (CSS handles reduced motion). */
  document.querySelectorAll('a[href^="#"]:not([data-soon]):not([data-store])').forEach((link) => {
    link.addEventListener('click', (event) => {
      const id = link.getAttribute('href');
      if (!id || id === '#') return;
      const target = document.querySelector(id);
      if (!target) return;
      event.preventDefault();
      target.scrollIntoView({ behavior: reducedMotion.matches ? 'auto' : 'smooth', block: 'start' });
      if (history.replaceState) history.replaceState(null, '', id);
    });
  });

  window.addEventListener('scroll', requestTick, { passive: true });
  window.addEventListener('resize', () => { measurePopout(); requestTick(); });
  if (reducedMotion.addEventListener) reducedMotion.addEventListener('change', () => { measurePopout(); onMotionChange(); });
  else if (reducedMotion.addListener) reducedMotion.addListener(() => { measurePopout(); onMotionChange(); });
  document.addEventListener('visibilitychange', requestTick);
  window.addEventListener('load', () => { measurePopout(); update(); });

  setupPopout();
  requestTick();

  // Expose a tiny hook for visual checks (screenshots, tests).
  window.__mallow = { update, measurePopout, showPopout };
})();
