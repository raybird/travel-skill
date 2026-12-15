# Travel Skills

**English** | [繁體中文](README.zh-TW.md) | [日本語](README.ja.md) | [한국어](README.ko.md)

A Travel Skill Library built for AI Agents. Its core skill, `travel-plan`, provides a verifiable, reproducible, and multilingual (`zh-TW` / `en` / `ja` / `ko`) execution contract shared by Agents, CLIs, and CI pipelines—working for any destination, with built-in Taiwan official data source references.

## 🗺️ Travel Plan

`skills/travel-plan` is currently at **v1.5.0**.

It structures travel planning into a fixed state machine:

```text
INGEST → RESEARCH → PLAN → VALIDATE → RENDER → COMPLETE
```

Core design:

- **Multilingual output (`trip.locale`)**: Supports Traditional Chinese (`zh-TW`), English (`en`), Japanese (`ja`), and Korean (`ko`) across Mobile HTML, Markdown, route maps, dates, durations, and UI labels (`format-html.sh --locales` lists all supported locales).
- **Destination-agnostic**: Plans itineraries for any destination, with built-in official open-data references for Taiwan (`references/taiwan-data-sources.md`).
- **Interactive mode**: Discusses requirements naturally like a travel advisor.
- **Batch mode**: Accepts JSON requests from another Agent, workflow, or CI without interactive follow-ups.
- **Canonical Request Schema**: `schemas/request.schema.json`.
- **Canonical Itinerary Schema**: `schemas/itinerary.schema.json`.
- **Stable Result Envelope**: `schemas/result.schema.json`, defining machine-readable `needs_input / needs_research / invalid / ready` states.
- **Single source of truth**: Markdown, Mobile HTML, and normalized JSON all render from the same itinerary JSON.
- **Deterministic normalization**: Never injects wall-clock time by default; identical inputs and formatter versions yield byte-identical normalized JSON.
- **Strict validation**: Final / batch output acts as a CI publish gate.
- **Snapshot replay**: Once external facts are fixed, an itinerary can be replayed offline without re-querying the web.
- **Explicit assumptions & decisions**: Batch defaults and planning trade-offs are recorded explicitly.
- **Cited facts & `to_verify`**: Distinguishes confirmed external evidence (with source URL and check date) from items still needing verification.
- **Per-traveler needs**: Tracks each traveler's interests, stamina/mobility needs, and per-segment highlights.
- **Deadline back-planning**: Supports `depart_after` and `arrive_by` constraints.
- **Rain plans & buffers**: Captures queue, parking, ride-hail, check-in buffers, and weather fallbacks.
- **List / Route-Map switch**: Mobile HTML includes an [archify](https://github.com/tt-a1i/archify)-inspired swimlane route map—one lane per day, transit labels on edges, click/tap any stop for details.
- **Color themes**: 5 WCAG-verified (≥ 4.5:1 contrast) themes (`coral`, `ocean`, `forest`, `amber`, `festival`) via `trip.theme`; `format-html.sh --themes [locale]` lists all themes.

## 🎨 Travel Editorial (Creative HTML Showcase)

`skills/travel-editorial` (**v1.0.0**) is the expressive companion skill for `travel-plan`.

- **Single source of truth**: Consumes the validated canonical itinerary JSON produced by `travel-plan` (never invents hours, prices, or routes).
- **Creative freedom**: Crafts bespoke, magazine/notebook/postcard-style single-file HTML tailored to the destination, season, and travelers across `zh-TW`, `en`, `ja`, and `ko`.
- **Guardrail verification**: Non-deterministic by design, but verified by `skills/travel-editorial/scripts/check-html.sh` for factual fidelity (all stops, rain plans, `to_verify`), `<html lang>` parity, mobile viewport, and URL safety.

## 📂 Project Structure

```text
travel-skills/
├── .github/
│   └── workflows/
│       └── validate-travel-skill.yml
├── skills/
│   ├── travel-plan/
│   │   ├── SKILL.md
│   │   ├── validate.sh
│   │   ├── schemas/
│   │   ├── assets/
│   │   ├── examples/
│   │   ├── references/
│   │   └── scripts/
│   └── travel-editorial/
│       ├── SKILL.md
│       ├── validate.sh
│       ├── references/
│       │   └── art-direction.md
│       └── scripts/
│           └── check-html.sh
├── README.md
├── README.zh-TW.md
├── README.ja.md
└── README.ko.md
```

## Installation

### Using Skill Linker

```bash
npx skill-linker --from https://github.com/raybird/travel-skill
```

Or from a local clone:

```bash
npx skill-linker ./travel-skills
```

Skill Linker detects the `skills` directory and lets you choose which Agent to install into.

## 💡 Everyday Scenarios (Which Skill to Use?)

Just talk to your Agent in plain language:

1. **Planning a practical trip to use on the road → `travel-plan`**
   > "Plan a 3-day family trip for 5 from Taichung to Taipei. Dad is driving, our youngest gets tired in the afternoon, and we must be home by 17:30 on Day 3. Give me a mobile HTML itinerary with rain plans."
   - Generates a **Utility Mobile HTML** (large type, Day tabs, sunny/rain toggle, swimlane route map, Google Maps links) built for reliable offline use while traveling.

2. **Adjusting plans mid-trip or before departure → `travel-plan`**
   > "Forecast says heavy rain on Day 2 afternoon—swap the outdoor stops to indoor options and move dinner 30 minutes earlier."
   - Updates the single canonical JSON, logs a clear revision note, and re-renders HTML/Markdown cleanly without breaking the rest of the trip.

3. **Creating a vivid showcase page to share with companions → `travel-editorial`**
   > "Turn this itinerary into an autumn travel-magazine / notebook-style webpage I can share in our family chat!"
   - Reads the same validated JSON and designs a bespoke layout, hero, and visual mood while guaranteeing every stop, rain plan, and `to_verify` note stays intact.

4. **Planning trips in another language or country → Multilingual (`zh-TW` / `en` / `ja` / `ko`)**
   > "Plan a 4-day Kyoto autumn trip in English with rail lines and rain backups."
   > "ソウル3泊4日のカフェ＆ショッピング旅行を日本語で計画して。"
   - Automatically matches your conversation language across dates, durations, transport labels, typography, and share controls.

## 🚀 Interactive Usage

Example:

> "Plan a 3-day family trip for 5 people from Taichung to Taipei. We must be back in Taichung by 17:30 on Day 3. Please include rain plans and generate a mobile HTML itinerary."

The Agent follows `SKILL.md` and the execution contract to gather requirements, verify external facts, build a canonical itinerary JSON (with `trip.locale` matching your language), validate it, and render the requested artifacts.

## 🤖 Batch Usage

See `examples/taipei-family-request.json` for a complete request. Batch agents return a stable envelope matching `result.schema.json`:

```json
{
  "status": "ready",
  "request_id": "demo-taipei-family-2026-10",
  "itinerary": {}
}
```

Missing hard requirements return `needs_input` with `missing_fields`; insufficient external facts return `needs_research`; strict validation failures return `invalid` with `issues`.

## ⚙️ Reproducible Pipeline

### Draft

```bash
skills/travel-plan/scripts/format-json.sh \
  itinerary.json normalized.json
```

Prints semantic warnings while still allowing interactive drafts.

### Final / CI

```bash
skills/travel-plan/scripts/format-json.sh --strict \
  itinerary.json normalized.json

skills/travel-plan/scripts/format-html.sh \
  normalized.json itinerary.html

skills/travel-plan/scripts/format-markdown.sh \
  normalized.json itinerary.md
```

`--strict` exits with code `2` on semantic issues and refuses to overwrite publishable output.

### Caller-Controlled Publication Timestamp

```bash
skills/travel-plan/scripts/format-json.sh --strict \
  --generated-at 2026-09-16T06:30:00Z \
  itinerary.json normalized.json
```

Wall-clock time is never injected by default. Use `--stamp-now` only when byte-reproducibility is not required.

## 🧪 Validation

```bash
bash skills/travel-plan/validate.sh
bash skills/travel-editorial/validate.sh
```

The validator checks:

- Skill, reference, and schema structure
- JSON schema syntax
- Strict semantic validation on the golden example
- Byte-stability across repeated runs on the same canonical input
- Caller-controlled timestamp preservation
- Strict failure protection against overwriting output
- Golden-file parity for Markdown and HTML renderers
- Route-map coverage (one lane per day, one node per segment, each linked to its list card)
- HTML escaping and unsafe URL filtering
- Color theme contrast (≥ 4.5:1), schema enum parity, and fallback behavior
- Localization key completeness across `zh-TW`, `en`, `ja`, and `ko`, schema enum parity, `<html lang>` output, and unknown-locale fallback

GitHub Actions runs the same validator on CI.

## Live Data vs. Reproducibility

Weather, opening hours, ticket prices, traffic, and temporary closures change over time, so re-querying the web will not always return identical facts.

This project draws a clear boundary:

1. `live` research fetches current facts;
2. Every confirmed external fact records its source URL and check date;
3. Once canonical itinerary and evidence are fixed, normalization, validation, and rendering are strictly deterministic;
4. Replaying an existing version uses `snapshot` without silently refreshing external data;
5. Refreshing real-world facts creates a new revision with `changes` entries.

See `skills/travel-plan/references/execution-contract.md` for full details.

---

*Travel Skills Project — executable, testable, multilingual travel planning for AI Agents.*
