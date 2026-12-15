# Art Direction Guide

This guide offers creative directions and typography notes for `travel-editorial`. These are **starting points, not rigid templates**—adapt or blend them to fit the trip.

## Visual Directions (Pick or Invent One)

| Direction | Best For | Visual Cues |
|---|---|---|
| **Editorial Magazine** | City breaks, food tours, architecture, culture | Generous whitespace, bold serif/display headlines, pull-quotes for daily highlights, asymmetric two-column desktop / clean single-column mobile |
| **Field Notebook / Scrapbook** | Family trips, road trips, mountain trails, nature | Warm paper tones, subtle dotted/ruled accents, stamp-like day badges, handwritten-feel callouts for traveler highlights & rain plans |
| **Coastal Postcard** | Beaches, islands, summer getaways | Airy sky/sea gradients, postcard-framed day headers, clean sunlit cards, crisp wave or compass SVG dividers |
| **Transit Zine** | Rail passes, multi-city train/metro trips | Ticket-stub headers, timetable-inspired monospace times, route-ribbon connectors between stops, crisp departure/arrival constraint callouts |
| **Minimal Lookbook** | Cafes, design districts, slow travel, solo trips | High-contrast monochrome + one accent hue, refined borders, quiet pacing, focused typography |

## Making It Feel Alive Without Breaking Usability

- **Hero & pacing**: Give the trip a memorable opening hero (title, dates, traveler roster, mood summary) and distinct visual rhythm between days.
- **Per-traveler personality**: Highlight each traveler's `highlights` with subtle color tags or badges so everyone immediately spots what is exciting for them.
- **Weather & rain plans**: Present rain plans as a clear toggle or side-by-side "If it rains" drawer—never hide them where readers might miss them.
- **Inline SVG accents**: Small, lightweight inline SVGs (route ribbons, weather icons, stamp badges, simple horizon dividers) work 100% offline without external image dependencies.
- **Print / offline friendliness**: Avoid relying on external JS/CSS frameworks. Keep the file self-contained.

## Multilingual Typography & Layout Notes

Match `<html lang="...">` and system fallback stacks to `trip.locale`:

- **`zh-TW` (Traditional Chinese)**: `'PingFang TC', 'Noto Sans TC', 'Microsoft JhengHei', sans-serif` (or `'Noto Serif TC'` for editorial headings). Keep line-height comfortable (`1.65–1.8`).
- **`en` (English)**: Pair an expressive display/serif heading with clean sans-serif body (`-apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif`). Mind longer button/badge labels.
- **`ja` (Japanese)**: `'Hiragino Sans', 'Yu Gothic', 'Noto Sans JP', sans-serif` (or `'Shippori Mincho' / 'Yu Mincho'` for magazine/heritage feel). Use `line-break: strict;` where helpful.
- **`ko` (Korean)**: `'Apple SD Gothic Neo', 'Malgun Gothic', 'Noto Sans KR', sans-serif`. Prefer `word-break: keep-all;` so Korean words wrap cleanly at spaces.
