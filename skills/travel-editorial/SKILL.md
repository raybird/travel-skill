---
name: travel-editorial
description: Creative, magazine-style HTML renderer for canonical travel itineraries (zh-TW, en, ja, ko). Takes a validated canonical itinerary JSON from travel-plan and crafts an expressive, bespoke, single-file editorial HTML page (travel magazine, field notebook, postcard zine, lookbook, etc.) tailored to the destination, season, and travelers—while enforcing factual fidelity, localization, responsiveness, and safety guardrails. Use when the user wants a visually rich, lively, bespoke, magazine/notebook/poster-style itinerary web page (雜誌風 / 手帳風 / 精裝展示版 / おしゃれな旅行ページ / 매거진 스타일 일정표).
license: MIT
compatibility: Designed for Agent Skills platform. Works with LLMs capable of writing self-contained HTML/CSS/SVG. Guardrail checker requires bash and jq 1.6+.
metadata:
  author: travel-skills
  version: "1.0.0"
  tags: travel, editorial, creative-html, design, itinerary, multilingual, i18n, agent-skill, 雜誌風, 手帳風, 旅行デザイン, 여행매거진
---

# Travel Editorial Agent Skill

## Overview

`travel-editorial` is the expressive presentation companion to `travel-plan`.

- **`travel-plan`** owns planning, research, strict validation, and deterministic utility outputs (JSON, Markdown, Mobile Utility HTML).
- **`travel-editorial`** takes a validated canonical itinerary JSON and crafts a **bespoke, lively, single-file HTML showcase** whose visual language fits the destination, season, and travelers.

Because visual creativity is intentionally open-ended, outputs from this skill are **non-deterministic** by design. Instead of locking layout to one template, this skill enforces **factual, multilingual, responsive, and safety guardrails** verified by `scripts/check-html.sh`.

## When to Use

- User already has a canonical itinerary JSON (or just planned one with `travel-plan`) and asks for a more vivid, magazine-style, notebook-style, or shareable showcase page
- User wants a bespoke aesthetic tailored to a specific vibe (e.g., Kyoto autumn zine, Okinawa coastal postcard, Taipei family scrapbook, Seoul cafe lookbook)
- User wants to keep the deterministic utility HTML for on-the-go navigation while also sharing an editorial version with companions

## Input Contract

- **Required input**: A canonical itinerary JSON conforming to `../travel-plan/schemas/itinerary.schema.json` (prefer output that passed `format-json.sh --strict`).
- If the user has not planned the trip yet, use `travel-plan` first to produce the validated canonical JSON—never invent unverified hours, prices, or routes inside this skill.

## Workflow

1. **Read the canonical JSON**: Inspect `trip` (`name`, `locale`, `duration_days`, `date`, `starting_point`, `transportation`, `theme`), `travelers`, `lodging`, `constraints`, `changes`, `itinerary`, and `summary`.
2. **Choose an art direction**: Pick a cohesive visual concept matching the destination, season, and group (see [Art Direction Guide](references/art-direction.md)). You are free to design custom layouts, typography pairings, subtle SVG motifs, day dividers, and interactive touches—do not clone `travel-plan`'s utility template verbatim.
3. **Author a single self-contained HTML file**:
   - Inline all CSS and JS so the file opens cleanly offline (optional Google Fonts are allowed with graceful system-font fallbacks for `zh-TW`, `en`, `ja`, and `ko`).
   - Output as a distinct filename such as `<slug>.editorial.html` so it never overwrites the deterministic utility HTML.
4. **Verify guardrails**:
   ```bash
   skills/travel-editorial/scripts/check-html.sh itinerary.editorial.html normalized.json
   ```
   Fix every reported failure before handing the file to the user.

## Non-Negotiable Guardrails

Creativity is encouraged everywhere **except** these invariants:

1. **Factual fidelity**: Every day, segment (`name`, `time`), hard constraint (`arrive_by` / `depart_after`), rain plan, lodging entry, source link, and `to_verify` warning from the canonical JSON MUST appear accurately. Never fabricate opening hours, prices, weather numbers, or omit `to_verify` flags.
2. **Locale consistency**: Set `<html lang="...">` to match `trip.locale` (`zh-TW`, `en`, `ja`, or `ko`; default `zh-TW`). Write every UI label, heading, button, and editorial transition in that language.
3. **Mobile-first readability**: Include `<meta name="viewport" content="width=device-width, initial-scale=1.0">`, avoid horizontal overflow on phone screens, and maintain readable text contrast (≥ 4.5:1 for body text).
4. **Safety**: Properly escape all text interpolated from JSON. Allow only `http://` or `https://` URLs on links—never emit `javascript:`, `data:` HTML links, or unescaped markup.
5. **Interactive essentials (when applicable)**: If the itinerary has rain plans, provide a clear way to inspect or toggle them. If it spans multiple days, provide smooth navigation between days.
6. **Honest boundary**: Do not claim the editorial HTML is byte-reproducible or a substitute for `travel-plan`'s strict CI artifacts.

## References & Tools

- Creative directions & multilingual typography tips: [Art Direction Guide](references/art-direction.md)
- Guardrail checker: `scripts/check-html.sh`
- Skill self-test: `bash skills/travel-editorial/validate.sh`
