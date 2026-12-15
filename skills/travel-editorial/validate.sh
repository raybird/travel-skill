#!/bin/bash
# Travel Editorial Skill - Validation Script
# Validates skill structure and exercises check-html.sh against valid and invalid fixtures.

set -u

SKILL_DIR="${1:-$(dirname "$0")}"
ERRORS=0

echo "Validating Travel Editorial Skill..."
echo "===================================="
echo ""

fail() {
    echo "  ❌ $1"
    ((ERRORS++))
}

if [[ ! -d "$SKILL_DIR" ]]; then
    echo "❌ Error: Skill directory not found: $SKILL_DIR"
    exit 1
fi

# Check SKILL.md
echo "Checking SKILL.md..."
if [[ -f "$SKILL_DIR/SKILL.md" ]]; then
    echo "  ✅ SKILL.md exists"
    head -1 "$SKILL_DIR/SKILL.md" | grep -q "^---" && echo "  ✅ Frontmatter start found" || fail "Missing frontmatter start"
    grep -q "^name: travel-editorial" "$SKILL_DIR/SKILL.md" && echo "  ✅ name field is correct" || fail "name field missing or incorrect"
    grep -q "^description:" "$SKILL_DIR/SKILL.md" && echo "  ✅ description field exists" || fail "description field missing"
else
    fail "SKILL.md not found"
fi

echo ""
echo "Checking references and scripts..."
[[ -f "$SKILL_DIR/references/art-direction.md" ]] && echo "  ✅ references/art-direction.md exists" || fail "references/art-direction.md not found"
if [[ -f "$SKILL_DIR/scripts/check-html.sh" ]]; then
    echo "  ✅ scripts/check-html.sh exists"
else
    fail "scripts/check-html.sh not found"
fi

echo ""
echo "Checking guardrail script behavior..."
if ! command -v jq >/dev/null 2>&1; then
    echo "  ⚠️  jq not found, skipping executable checks"
else
    TMP_DIR=$(mktemp -d)
    trap 'rm -rf "$TMP_DIR"' EXIT

    cat > "$TMP_DIR/trip.json" <<'JSON'
{
  "trip": { "name": "Kyoto Autumn & Tea", "locale": "en", "duration_days": 1 },
  "itinerary": [
    {
      "day": 1,
      "segments": [
        {
          "time": "09:00",
          "type": "attraction",
          "name": "Kiyomizu-dera",
          "to_verify": "Confirm autumn night illumination hours",
          "rain_plan": { "name": "Kyoto National Museum", "reason": "Heavy rain" }
        }
      ]
    }
  ]
}
JSON

    cat > "$TMP_DIR/good.html" <<'HTML'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Kyoto Autumn &amp; Tea</title>
</head>
<body>
  <h1>Kyoto Autumn &amp; Tea</h1>
  <article>
    <h2>Kiyomizu-dera</h2>
    <p>To verify: Confirm autumn night illumination hours</p>
    <aside>Rain plan: Kyoto National Museum</aside>
  </article>
</body>
</html>
HTML

    if bash "$SKILL_DIR/scripts/check-html.sh" "$TMP_DIR/good.html" "$TMP_DIR/trip.json" >/dev/null 2>&1; then
        echo "  ✅ check-html.sh accepts valid editorial HTML matching JSON"
    else
        fail "check-html.sh rejected valid editorial HTML"
    fi

    # Negative test 1: wrong locale
    sed 's/lang="en"/lang="ja"/' "$TMP_DIR/good.html" > "$TMP_DIR/bad-lang.html"
    if bash "$SKILL_DIR/scripts/check-html.sh" "$TMP_DIR/bad-lang.html" "$TMP_DIR/trip.json" >/dev/null 2>&1; then
        fail "check-html.sh accepted mismatched <html lang>"
    else
        echo "  ✅ check-html.sh rejects mismatched <html lang>"
    fi

    # Negative test 2: missing rain_plan / segment
    grep -v "Kyoto National Museum" "$TMP_DIR/good.html" > "$TMP_DIR/missing-stop.html"
    if bash "$SKILL_DIR/scripts/check-html.sh" "$TMP_DIR/missing-stop.html" "$TMP_DIR/trip.json" >/dev/null 2>&1; then
        fail "check-html.sh accepted HTML missing a rain_plan stop"
    else
        echo "  ✅ check-html.sh rejects HTML missing stops or rain plans"
    fi

    # Negative test 3: unsafe javascript: URL
    sed 's|</body>|<a href="javascript:alert(1)">x</a></body>|' "$TMP_DIR/good.html" > "$TMP_DIR/unsafe.html"
    if bash "$SKILL_DIR/scripts/check-html.sh" "$TMP_DIR/unsafe.html" "$TMP_DIR/trip.json" >/dev/null 2>&1; then
        fail "check-html.sh accepted javascript: URL"
    else
        echo "  ✅ check-html.sh rejects unsafe javascript: URLs"
    fi
fi

echo ""
echo "===================================="
if [[ $ERRORS -eq 0 ]]; then
    echo "✅ Validation passed! Travel Editorial skill and guardrails are valid."
    exit 0
else
    echo "❌ Validation completed with $ERRORS error(s)"
    exit 1
fi
