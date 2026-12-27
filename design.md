# Mallow — design brief

Mallow is a placeholder name for a free, iPhone-first baby-tracking app. The
marketing page recreates the calm, earthy feel of a modern baby tracker without
copying any existing brand's artwork. All illustrations and doodles are original,
hand-drawn outlines.

## Tone

Honest, dry and warm — like tired parents talking to other tired parents. Short,
plainspoken sentences with real numbers. No hype. No emoji.

## Colour tokens

```css
:root {
  --ink:        #1D1D1B;   /* headlines, primary text, App Store button */
  --ink-soft:   #5A5B48;   /* body copy (olive grey) */
  --ink-muted:  #55564B;   /* eyebrow, second line of headlines */
  --ink-faint:  #76785E;   /* captions */
  --paper:      #F6F7F4;   /* base page + in-app background */
  --surface:    #DBDBCF;   /* in-app cards (sage/khaki) */
  --sunken:     #E3E5D8;   /* chips, nap pill */
  --action:     #45502B;   /* olive — in-app accents */
  --accent:     #FEE951;   /* lemon yellow — the ONLY bright colour */
  --night:      #1D1D1B;   /* night section background, fading to #2B2C22 */
  --border:     rgba(104,110,78,.10);
  --rule:       rgba(29,29,27,.07);
  --radius:     24px;
  --gutter:     20px;
  --gap:        16px;
}
```

- Day background (nav and hero): `linear-gradient(#F6F7F4, #EDEFEC 14%, #F0F1EC 30%, #F3F2EB 45%, #EEF0E4 78%, #EBEEE1)`.
- Muted earthy sage and olive; lemon yellow is the only bright colour. No blue, no pink.
- Headlines: Figtree 500, line-height ~1.0, tracking -0.035em. Hero 56–64px, section 48–52px.
- Two-tone headlines: the last phrase is `--ink-muted` (or cream at 60% opacity on dark).
- Body: Inter 16px/24px, `--ink-soft`.
- Eyebrow: Inter 11px uppercase, tracking 0.12em, preceded by a 40px horizontal rule.
- Radii: in-app cards 16–24px, phone frame ~44px, pills 999px.
- Floating-card shadow: `0 2px 3px rgba(29,29,27,.16), 0 40px 80px rgba(29,29,27,.24), inset 0 1px 1px rgba(255,255,255,.22)`.
- Illustrations: black single-weight hand-drawn outline doodles, selective lemon-yellow fills.

## 1. Sticky glass nav

- 68px tall, fixed top; background `rgba(246,247,244,.66)`,
  `backdrop-filter: saturate(1.4) blur(14px)`, 1px bottom border `var(--rule)`.
- Left: bold, rounded, chunky wordmark.
- Right: `Features ▾ · Apple Watch · MCP · About` in 14px/500 ink, then a compact black
  App Store button (Apple logo + “Download on the / App Store”).
- Stays glassy over light and dark sections; switches links to cream over dark.

## 2. Hero (daylight)

- Centered content starting ~100px below the nav.
- Headline, two lines: “Nobody has to ask / when the last feed was.”
- Subcopy (max-width 340px): “Feeds, diapers, sleep and growth — logged in about five
  seconds, on every caregiver's phone.”
- Buttons: black App Store button ~52px tall; ghost pill “Bring your history →”
  (transparent, 1px `var(--border)`, 16px/500 ink, 52px tall, 24px side padding).
- Microcopy 13px `--ink-soft`: “Free, and no subscription. Not a trial.”
- Centered phone mockup on `--paper`, realistic black iPhone frame (~44px radius):
  - Status bar 8:23.
  - Mini logo + dark avatar “AP”.
  - “Today” / “Luz” / “4 months old”.
  - `--surface` card: “Connect Mallow to your AI — Ask questions about your baby
    using their real data. Learn more ›” with × and a tiny doodle.
  - `--sunken` nap pill: “Next nap likely 10:40–11:10” with × (moon doodle, no emoji).
  - Large Feed card: outline bottle icon, + button, “Last feeding 2h 10m ago”, huge
    “120” with small “mL”.
  - 2-up grid: Sleep (1h 05m ago), Diaper (wet), Pump (90 mL today), Tummy time
    (12m today), each with doodle icon and +.
  - Floating bottom tab bar: Activity · History · Trends · Growth · Food; active tab
    has a lemon-yellow circular halo.
- Doodle piles: ~30 outline baby objects per side spill from the bottom corners in a
  dense heap (bottles, pacifiers, rattles, stars, ducks, blocks, owl, teddy, giraffe,
  thermometer, socks and more) with selective yellow fills. Gentle parallax; settle
  on load.

## 3. The Home Screen (night falls)

- As the hero scrolls away the background crossfades from day gradient to `--night`,
  shading toward dark olive at the bottom. Text becomes cream `#F2F2ED`.
- Clock rail: fixed vertical ruler of thin tick marks on the right edge; a small time
  label slides along it and reads 4:12am → 4:33am → 4:42am as the section scrolls.
- Two columns:
  - Left: eyebrow “THE HOME SCREEN”; headline “See the last feed / at a glance.”
    (second line 60% opacity); paragraph: “It is 4am, neither of you can remember, and
    neither of you wants to be the one who asks. The card at the top of the home screen
    already says: 4h 50m ago, 90ml.” Large cream outline doodle of a parent cradling a
    feeding baby, with one yellow dot.
  - Right: smaller phone showing the same home screen with a tiny doodle perched on top.
    The Feed card pops out ~1.5×, overlapping the phone's left edge, `--surface` with
    the deep shadow: bottle icon, +, “Feed / Last feeding 4h 50m ago”, huge “90 mL”.
- Pop-out animation: as the section enters, the card scales up from its spot in the
  phone and slides left into place (500ms ease-out).

## Do / Don't

- Do: earthy neutrals, one lemon accent, two-tone headlines, real app UI as hero
  imagery, generous whitespace, specific copy with real times and amounts.
- Don't: bright gradients, blue links, stock photos, emoji in copy, bouncy animation,
  or yellow text.
- Respect `prefers-reduced-motion`: no settle/parallax/pop-out animation; content is
  immediately in its final state.

## Android app translation

The Android app (Flutter) uses the same tokens and tone:

- `--paper` background; Figtree for display text; Inter for body.
- Home / Activity tab = the home screen shown in the phone mockup: AI card, nap pill,
  Feed card, Sleep / Diaper / Pump / Tummy time grid, floating 5-tab bar.
- Logging sheets use pills and large tap targets; data is stored locally on device
  (no account, no network, no analytics).
- Tabs: Activity, History, Trends, Growth, Food.
