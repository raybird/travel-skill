#!/bin/bash
# Travel Editorial - Guardrail Checker
# Verifies non-negotiable invariants on creative HTML outputs without restricting visual style.

set -euo pipefail

usage() {
    cat <<'EOF'
Usage: check-html.sh <output.html> [itinerary.json]

Checks:
  - HTML5 doctype, <html lang="...">, and responsive viewport meta tag
  - No javascript: URLs and no unfilled {{PLACEHOLDER}} tokens
  - When itinerary.json is supplied:
      * <html lang> matches trip.locale (default: zh-TW)
      * trip.name, every segment.name, and every rain_plan.name appear in the HTML
      * every non-empty to_verify note is preserved in the HTML
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" || $# -lt 1 ]]; then
    usage
    [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]] && exit 0 || exit 64
fi

HTML_FILE="$1"
JSON_FILE="${2:-}"
ERRORS=0

fail() {
    echo "  ❌ $1" >&2
    ERRORS=$((ERRORS + 1))
}

pass() {
    echo "  ✅ $1"
}

if [[ ! -f "$HTML_FILE" ]]; then
    echo "Error: HTML file not found: $HTML_FILE" >&2
    exit 1
fi

if grep -qiE '<!doctype[[:space:]]+html' "$HTML_FILE"; then
    pass "HTML5 doctype present"
else
    fail "missing <!DOCTYPE html>"
fi

if grep -qiE '<meta[^>]+name=["'\'']viewport["'\'']' "$HTML_FILE"; then
    pass "viewport meta tag present"
else
    fail "missing responsive viewport meta tag"
fi

if grep -qiE 'href=["'\''][[:space:]]*javascript:' "$HTML_FILE"; then
    fail "unsafe javascript: URL found"
else
    pass "no javascript: URLs found"
fi

if grep -qE '\{\{[A-Z0-9_]+\}\}' "$HTML_FILE"; then
    fail "unfilled {{PLACEHOLDER}} token found"
else
    pass "no unfilled placeholder tokens"
fi

html_lang=$(grep -oiE '<html[^>]*lang=["'\''][^"'\'']+["'\'']' "$HTML_FILE" | head -1 | sed -E 's/.*lang=["'\'']([^"'\'']+)["'\''].*/\1/' || true)
if [[ -n "$html_lang" ]]; then
    pass "<html lang=\"$html_lang\"> present"
else
    fail "missing lang attribute on <html>"
fi

if [[ -n "$JSON_FILE" ]]; then
    if [[ ! -f "$JSON_FILE" ]]; then
        echo "Error: JSON file not found: $JSON_FILE" >&2
        exit 1
    fi
    if ! command -v jq >/dev/null 2>&1; then
        echo "Error: jq is required when checking against itinerary.json" >&2
        exit 1
    fi

    expected_locale=$(jq -r '.trip.locale // "zh-TW"' "$JSON_FILE")
    if [[ "$html_lang" == "$expected_locale" ]]; then
        pass "<html lang> matches trip.locale ($expected_locale)"
    else
        fail "<html lang=\"$html_lang\"> does not match trip.locale ($expected_locale)"
    fi

    # Check factual fidelity: trip.name, all segment names, rain_plan names, and to_verify strings.
    missing_items=0
    while IFS=$'\t' read -r kind raw escaped; do
        [[ -n "$raw" ]] || continue
        if ! grep -qF -- "$raw" "$HTML_FILE" && ! grep -qF -- "$escaped" "$HTML_FILE"; then
            fail "missing $kind in HTML: $raw"
            missing_items=$((missing_items + 1))
        fi
    done < <(jq -r '
        def pair($k): select(type == "string" and length > 0) | [$k, ., (@html)] | @tsv;
        (.trip.name | pair("trip.name")),
        (.itinerary[]?.segments[]? | (.name | pair("segment.name")), (.rain_plan.name? | pair("rain_plan.name"))),
        (.. | objects | .to_verify? | pair("to_verify"))
    ' "$JSON_FILE")

    if [[ "$missing_items" -eq 0 ]]; then
        pass "all trip/segment/rain_plan names and to_verify notes preserved"
    fi
fi

if [[ "$ERRORS" -gt 0 ]]; then
    echo "Guardrail check failed with $ERRORS error(s)." >&2
    exit 1
fi

echo "All editorial HTML guardrails passed."
