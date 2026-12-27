# -*- coding: utf-8 -*-
"""Assemble site/index.html from the partials in site-src/ (run from anywhere).

    python site-src/build_html.py
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(os.path.dirname(HERE), "site")
SPRITE = open(os.path.join(HERE, "_sprite.html"), encoding="utf-8").read()
PILES = open(os.path.join(HERE, "_piles.html"), encoding="utf-8").read()

BRAND_MARK = """<svg class="brand__mark" viewBox="0 0 32 32" aria-hidden="true">
        <path d="M7.2 17.6c0-6.5 3.3-10.2 8.8-10.2s8.8 3.7 8.8 10.2c0 5.4-3.1 8.3-8.8 8.3s-8.8-2.9-8.8-8.3z" fill="#FEE951"/>
        <path d="M16 7.6c-.2-3 1.2-5.2 4.2-6.4.6 3-1 5.3-4.2 6.4zM15.6 7.8c-2.8-.4-4.7-2-5.5-4.8 2.9.1 4.8 1.8 5.5 4.8z" fill="currentColor"/>
        <path d="M11.7 18.2c.2 1.3 1 2 2.4 2.1M20.3 18.2c-.2 1.3-1 2-2.4 2.1" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/>
      </svg>"""

APPLE_LOGO = """<svg class="apple" viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M16.6 12.8c0-2.5 2-3.7 2.1-3.8-1.2-1.7-3-2-3.6-2-1.5-.2-3 .9-3.8.9-.8 0-2-.9-3.3-.9-1.7 0-3.3 1-4.2 2.5-1.8 3.1-.5 7.7 1.3 10.2.9 1.2 1.9 2.6 3.2 2.5 1.3-.1 1.8-.8 3.4-.8s2 .8 3.4.8c1.4 0 2.3-1.2 3.2-2.5 1-1.4 1.4-2.8 1.4-2.9-.1 0-3.1-1.2-3.1-4zM14.1 5.3c.7-.9 1.2-2.1 1-3.3-1.1 0-2.4.7-3.2 1.6-.7.8-1.3 2-1.1 3.2 1.2.1 2.5-.6 3.3-1.5z"/></svg>"""

STATUS_ICONS = """<span class="statusbar__icons" aria-hidden="true">
          <svg viewBox="0 0 18 12" width="16" height="11"><g fill="currentColor"><rect x="0" y="8" width="3" height="4" rx="1"/><rect x="5" y="5.5" width="3" height="6.5" rx="1"/><rect x="10" y="3" width="3" height="9" rx="1"/><rect x="15" y="0" width="3" height="12" rx="1"/></g></svg>
          <svg viewBox="0 0 16 12" width="15" height="11"><g fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round"><path d="M1.5 4.3c3.6-3.3 9.4-3.3 13 0"/><path d="M4 7c2.2-2 5.8-2 8 0"/><circle cx="8" cy="10" r="1.2" fill="currentColor" stroke="none"/></g></svg>
          <svg viewBox="0 0 25 12" width="23" height="11"><rect x="0.7" y="0.7" width="20" height="10.6" rx="3" fill="none" stroke="currentColor" stroke-width="1.3" opacity=".55"/><rect x="2.6" y="2.6" width="15.4" height="6.8" rx="1.6" fill="currentColor"/><path d="M22.6 4.1v3.8c1.1-.3 1.5-1 1.5-1.9s-.4-1.6-1.5-1.9z" fill="currentColor" opacity=".6"/></svg>
        </span>"""


def tab(icon, label, active=False):
    cls = "tab tab--active" if active else "tab"
    return f"""<span class="{cls}"><span class="tab__icon"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#{icon}"/></svg></span><span class="tab__label">{label}</span></span>"""


def mini_card(icon, title, meta):
    return f"""<div class="mini-card">
            <div class="mini-card__top"><span class="icon-disc icon-disc--sm"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#{icon}"/></svg></span><span class="add-btn add-btn--sm"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#i-plus"/></svg></span></div>
            <p class="mini-card__title">{title}</p>
            <p class="mini-card__meta">{meta}</p>
          </div>"""


def build_phone(variant="hero"):
    night = variant == "night"
    feed_meta = "Last feeding 4h 50m ago" if night else "Last feeding 2h 10m ago"
    feed_amt = "90" if night else "120"
    sleep_meta = "35m ago" if night else "1h 05m ago"
    classes = "phone phone--night" if night else "phone"
    label = (
        "Mallow app home screen at night showing Luz, 4 months old, last feeding 4 hours 50 minutes ago, 90 millilitres."
        if night
        else "Mallow app home screen for Luz, 4 months old: last feeding 2 hours 10 minutes ago, 120 millilitres, with sleep, diaper, pump and tummy time cards."
    )
    return f"""<div class="{classes}" role="img" aria-label="{label}">
      <div class="phone__frame">
        <div class="phone__island"></div>
        <div class="phone__screen">
          <div class="statusbar"><span class="statusbar__time">8:23</span>{STATUS_ICONS}</div>
          <div class="appbar">
            <span class="mini-brand">{BRAND_MARK.replace('brand__mark', 'mini-brand__mark')}<span>mallow</span></span>
            <span class="avatar">AP</span>
          </div>
          <div class="baby-row">
            <div><p class="label-small">Today</p><p class="baby-name">Luz</p></div>
            <p class="baby-age">4 months old</p>
          </div>
          <div class="ai-card">
            <span class="ai-card__icon"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#i-spark"/></svg></span>
            <div class="ai-card__copy"><p class="ai-card__title">Connect Mallow to your AI</p><p class="ai-card__body">Ask questions about your baby using their real data. <span class="ai-card__link">Learn more ›</span></p></div>
            <span class="card-x ai-card__x"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#i-close"/></svg></span>
          </div>
          <div class="nap-pill">
            <svg class="nap-pill__moon" viewBox="0 0 24 24" aria-hidden="true"><use href="#i-moon"/></svg>
            <span class="nap-pill__text">Next nap likely <strong>10:40–11:10</strong></span>
            <span class="card-x"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#i-close"/></svg></span>
          </div>
          <div class="feed-card" data-feed-card>
            <div class="feed-card__top">
              <span class="icon-disc"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#i-bottle"/></svg></span>
              <span class="add-btn"><svg viewBox="0 0 24 24" aria-hidden="true"><use href="#i-plus"/></svg></span>
            </div>
            <div class="feed-card__copy">
              <p class="card-title">Feed</p>
              <p class="card-meta">{feed_meta}</p>
            </div>
            <p class="feed-amount"><span class="feed-amount__num">{feed_amt}</span><span class="feed-amount__unit">mL</span></p>
          </div>
          <div class="mini-grid">
            {mini_card("i-sleep", "Sleep", sleep_meta)}
            {mini_card("i-diaper", "Diaper", "wet")}
            {mini_card("i-pump", "Pump", "90 mL today")}
            {mini_card("i-tummy", "Tummy time", "12m today")}
          </div>
          <div class="tabbar">
            {tab("i-sun", "Activity", True)}
            {tab("i-history", "History")}
            {tab("i-trends", "Trends")}
            {tab("i-growth", "Growth")}
            {tab("i-food", "Food")}
          </div>
          <div class="home-indicator"></div>
        </div>
      </div>
    </div>"""


PARENT_DOODLE = """<svg class="parent-doodle" viewBox="0 0 480 300" role="img" aria-label="Line drawing of a tired parent cradling a baby and holding a bottle, with one yellow dot.">
          <g fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round">
            <!-- parent hair bun and head -->
            <path d="M150 60c-9-5-14-14-12-24 2-11 13-18 25-16 12 2 19 11 19 22"/>
            <path d="M147 45c4-7 11-10 19-9M143 65c8-7 17-9 27-5"/>
            <path d="M166 57c-17 13-26 36-19 58 6 20 25 35 48 35 15 0 28-7 35-20 8-16 4-38-7-54-12-17-37-29-57-19z"/>
            <path d="M188 62c10-5 21-4 30 3 5 4 8 9 9 15"/>
            <path d="M197 88c4 3 8 3 12 0M228 91c2 2 2 5 0 7-2 2-4 3-7 3M214 112c7 4 14 4 21 0"/>
            <path d="M172 139c-14 15-23 38-25 63-2 21 0 42 8 59 5 11 13 18 25 20"/>
            <!-- shoulder, chest and seated lap -->
            <path d="M180 136c28 15 54 35 75 59 9 11 20 16 34 17 17 1 37 3 53 10 22 10 37 24 58 29 17 4 33 1 44-9"/>
            <path d="M156 281c8 10 24 15 44 16 38 2 83 1 119-5 25-4 47-11 60-23"/>
            <!-- far arm wrapping the baby -->
            <path d="M186 151c19 25 39 47 65 62 25 14 55 21 89 23"/>
            <path d="M197 147c27 9 49 25 67 46"/>
            <!-- baby head -->
            <path d="M318 176c-16 1-28 12-29 28-1 18 12 33 32 34 21 1 36-12 37-31 1-18-16-32-40-31z"/>
            <path d="M322 170c1-6 5-9 11-9M318 178c8-11 22-13 33-5"/>
            <path d="M328 194c3 2 6 2 9 1M359 199c1 4-1 7-4 8M345 217c6-1 11-4 14-9"/>
            <!-- swaddle -->
            <path d="M302 220c-16 5-33 9-49 10-23 1-42 12-53 28 25 16 62 22 99 15 20-4 37-11 50-22-20 0-35-9-47-31z"/>
            <path d="M231 247c25 6 50 4 75-7M282 225c9 8 20 15 33 19M218 274c19 7 41 9 63 7"/>
            <!-- tiny baby arm -->
            <path d="M311 234c7-8 14-13 23-15 5 5 2 11-7 16"/>
            <!-- bottle held to baby's mouth -->
            <path d="M366 190c14-11 26-20 39-28 3-1 6 1 8 3l24 26c2 2 2 6 0 8-13 12-25 22-38 31-3 2-6 2-8-1l-25-27c-2-3-1-7 0-12z"/>
            <path d="M399 171c2-8 7-13 15-16 4 4 6 9 5 15"/>
            <path d="M374 197l26 27M404 177l17 18"/>
            <path d="M383 185c2 2 4 3 6 4M392 178c2 2 4 3 6 4"/>
            <!-- parent supporting hand at the bottle -->
            <path d="M212 159c20 1 37 8 50 21 12 12 27 19 45 22"/>
            <path d="M308 202c9-5 18-6 28-2 5 2 6 7 1 9-7 2-15 3-23 2M313 211c7-1 14-1 21 1"/>
            <!-- bottle cap: the one yellow dot -->
            <circle cx="434" cy="152" r="6.5" fill="#FEE951" stroke="none"/>
            <!-- small sleepy stars, line only -->
            <path d="M99 93l3 8 8 3-8 3-3 8-3-8-8-3 8-3zM407 54l2.4 6.5 6.5 2.4-6.5 2.4-2.4 6.5-2.4-6.5-6.5-2.4 6.5-2.4z"/>
            <path d="M77 183c4 4 8 6 14 7M84 199c3 2 6 3 10 3"/>
            <!-- ground scribble -->
            <path d="M116 296c34-9 80-11 124-7 50 4 105 10 159 3" opacity=".45"/>
          </g>
        </svg>"""

POPOUT = """<div class="popout" id="popout" aria-hidden="true">
            <div class="popout__top">
              <span class="icon-disc icon-disc--pop"><svg viewBox="0 0 24 24"><use href="#i-bottle"/></svg></span>
              <span class="add-btn add-btn--pop"><svg viewBox="0 0 24 24"><use href="#i-plus"/></svg></span>
            </div>
            <p class="popout__title">Feed</p>
            <p class="popout__meta">Last feeding 4h 50m ago</p>
            <p class="popout__amount"><span class="popout__num">90</span><span class="popout__unit">mL</span></p>
          </div>"""

HTML = f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Mallow — Nobody has to ask when the last feed was</title>
  <meta name="description" content="Mallow is a free baby tracker for feeds, diapers, sleep and growth. Logged in about five seconds, on every caregiver's phone.">
  <meta name="theme-color" content="#F6F7F4">
  <link rel="icon" href="assets/favicon.svg" type="image/svg+xml">
  <link rel="preload" href="assets/fonts/figtree-var.woff2" as="font" type="font/woff2" crossorigin>
  <link rel="preload" href="assets/fonts/inter-var.woff2" as="font" type="font/woff2" crossorigin>
  <script>document.documentElement.classList.add('js');</script>
  <link rel="stylesheet" href="styles.css">
  <script src="app.js" defer></script>
</head>
<body>
  <a class="skip-link" href="#hero">Skip to content</a>

  <!-- Day + night background layers, crossfaded by scroll -->
  <div class="bg-day" aria-hidden="true"></div>
  <div class="bg-night" aria-hidden="true"></div>

{SPRITE}
  <header class="nav" id="site-nav">
    <div class="nav__inner">
      <a class="brand" href="#hero" aria-label="Mallow home">
        {BRAND_MARK}
        <span class="brand__word">mallow</span>
      </a>
      <nav class="nav__links" aria-label="Primary">
        <a href="#home-screen">Features <span class="nav__caret" aria-hidden="true"></span></a>
        <a href="#home-screen" data-soon="Apple Watch">Apple Watch</a>
        <a href="#home-screen" data-soon="MCP">MCP</a>
        <a href="#home-screen" data-soon="About">About</a>
      </nav>
      <a class="store-btn store-btn--compact" href="#home-screen" data-store aria-label="Download Mallow on the App Store">
        {APPLE_LOGO}
        <span class="store-btn__copy"><span class="store-btn__small">Download on the</span><span class="store-btn__big">App Store</span></span>
      </a>
    </div>
  </header>

  <main>
    <!-- ============================== HERO ============================== -->
    <section class="hero" id="hero" aria-labelledby="hero-title">
      <div class="hero__copy">
        <h1 class="hero__title" id="hero-title">Nobody has to ask<br><span class="tone">when the last feed was.</span></h1>
        <p class="hero__sub">Feeds, diapers, sleep and growth — logged in about five seconds, on every caregiver's phone.</p>
        <div class="hero__actions">
          <a class="store-btn store-btn--hero" href="#home-screen" data-store aria-label="Download Mallow on the App Store">
            {APPLE_LOGO}
            <span class="store-btn__copy"><span class="store-btn__small">Download on the</span><span class="store-btn__big">App Store</span></span>
          </a>
          <a class="ghost-btn" href="#home-screen">Bring your history <span class="ghost-btn__arrow" aria-hidden="true">→</span></a>
        </div>
        <p class="hero__micro">Free, and no subscription. Not a trial.</p>
      </div>

      <div class="hero__stage">
        <div class="hero__piles">
{PILES}
        </div>
        <div class="hero__phone">
          {build_phone("hero")}
        </div>
      </div>
    </section>

    <!-- ============================== THE HOME SCREEN ============================== -->
    <section class="night" id="home-screen" aria-labelledby="home-screen-title">
      <div class="clock-rail" id="clock-rail" aria-hidden="true">
        <div class="clock-rail__ticks"></div>
        <div class="clock-rail__label" id="clock-label"><span class="clock-rail__hand"></span><span id="clock-text">4:12am</span></div>
      </div>

      <div class="night__inner">
        <div class="night__copy">
          <p class="eyebrow eyebrow--night"><span class="eyebrow__line" aria-hidden="true"></span>The Home Screen</p>
          <h2 class="night__title" id="home-screen-title">See the last feed<br><span class="tone">at a glance.</span></h2>
          <p class="night__body">It is 4am, neither of you can remember, and neither of you wants to be the one who asks. The card at the top of the home screen already says: 4h 50m ago, 90ml.</p>
          {PARENT_DOODLE}
        </div>

        <div class="night__visual">
          <svg class="perch-doodle" viewBox="0 0 64 64" aria-hidden="true"><use href="#d-owl"/></svg>
          <span class="perch-mark perch-mark--one" aria-hidden="true"></span>
          <span class="perch-mark perch-mark--two" aria-hidden="true"></span>
          <div class="night__phone">
            {build_phone("night")}
          </div>
          {POPOUT}
        </div>
      </div>
    </section>
  </main>

  <div class="toast" id="toast" role="status" aria-live="polite"></div>
</body>
</html>
"""

out = os.path.join(ROOT, "index.html")
with open(out, "w", encoding="utf-8", newline="\n") as f:
    f.write(HTML)
print("wrote", out, len(HTML), "chars")
