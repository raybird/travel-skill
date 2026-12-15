#!/bin/bash
# Travel Plan - HTML Output Formatter
# Renders assets/html-template.html with itinerary JSON (schema: references/output-formats.md)
# style.css is inlined so the output is a single file that works offline.

set -euo pipefail

INPUT_FILE="${1:-/dev/stdin}"
OUTPUT_FILE="${2:-/dev/stdout}"
TEMPLATE_DIR="${3:-$(dirname "$0")/../assets}"

source "$(dirname "$0")/lib/common.sh"

# Every value is HTML-escaped (esc) or JSON-encoded for <script> (js),
# and placeholders are replaced in a single pass so values are never re-scanned.
JQ_PROGRAM=$(cat << 'JQ'
include "itinerary";
include "route-map";
include "themes";
include "i18n";

def board($time): "<span class=\"board-time\">\($time | esc)</span>";

def lines_html: map(select(present)) | join("\n");

def link($href; $class; $label): "<a class=\"\($class)\" href=\"\($href | esc)\" target=\"_blank\" rel=\"noopener\">\($label)</a>";

def member_chip: "<span class=\"member-chip\">\(member_label | esc)</span>";

def transit_html($loc):
    .transit as $transit
    | if $transit == null then empty else
        "<div class=\"transit\">"
        + "<div class=\"transit-head\">"
        + (if $transit.mode then "<span class=\"transit-mode\">\($transit.mode | mode_label($loc) | esc)</span>" else "" end)
        + ([($transit.lines // [])[] | "<span class=\"line line-\(line_code)\">\(line_name($loc) | esc)</span>"] | join(""))
        + (if $transit.duration_minutes then "<span class=\"duration\">\($transit.duration_minutes | approx_duration($loc) | esc)</span>" else "" end)
        + "</div>"
        + (if $transit.summary then "<p>\($transit.summary | esc)</p>" else "" end)
        + (if $transit.call_at then "<p class=\"call-at\">🚕 \(fmt($loc; "call_at"; { time: board($transit.call_at) }))</p>" else "" end)
        + "</div>"
      end;

def highlights_html($travelers):
    (.highlights // {}) as $highlights
    | if ($highlights | length) == 0 then empty else
        "<ul class=\"highlights\">"
        + ([$travelers[] | select($highlights[.id] != null)
            | "<li class=\"member-\(.color | esc)\">\(member_chip)<span>\($highlights[.id] | esc)</span></li>"] | join(""))
        + "</ul>"
      end;

def links_html($loc):
    [
        (map_url_for | link(.; "map-btn"; t($loc; "map_btn") | esc)),
        (directions_url_for | link(.; "map-btn map-btn-route"; t($loc; "route_btn") | esc)),
        ((.sources // [])[] | select(.url | is_safe_url)
            | link(.url; "source-link"; "🔗 \(.title // t($loc; "source_default") | esc)\(if .checked_at then fmt($loc; "source_checked"; { date: (.checked_at | esc) }) else "" end)"))
    ]
    | if length > 0 then "<div class=\"links\">\(join(""))</div>" else empty end;

def segment_body($travelers; $badge; $loc):
    type_tag($loc) as $tag
    | [
        "<div class=\"segment-head\">"
            + (if .time then board(.time) else "" end)
            + (if $tag then "<span class=\"spot-tag \($tag[1])\">\($tag[0] | esc)</span>" else "" end)
            + (if .duration_minutes then "<span class=\"duration\">\(.duration_minutes | approx_duration($loc) | esc)</span>" else "" end)
            + $badge
            + "</div>",
        "<h3>\(.name // "" | esc)</h3>",
        transit_html($loc),
        (if .notes then "<p class=\"notes\">\(.notes | esc)</p>" else empty end),
        (if (.tips // []) | length > 0 then "<ul class=\"tips\">\([.tips[] | "<li>\(esc)</li>"] | join(""))</ul>" else empty end),
        (if .buffer_minutes then
            "<p class=\"buffer\">\(
                if .buffer_notes then
                    fmt($loc; "buffer_text_notes"; { dur: (.buffer_minutes | duration_text($loc) | esc), notes: (.buffer_notes | esc) })
                else
                    fmt($loc; "buffer_text"; { dur: (.buffer_minutes | duration_text($loc) | esc) })
                end
            )</p>"
         else empty end),
        highlights_html($travelers),
        (if .to_verify then "<p class=\"verify\">\(t($loc; "to_verify_prefix") | esc)\(.to_verify | esc)</p>" else empty end),
        (if .reason then "<p class=\"plan-reason\">\(t($loc; "reason_prefix") | esc)\(.reason | esc)</p>" else empty end),
        links_html($loc)
      ]
    | lines_html;

def segment_html($travelers; $id; $loc):
    . as $segment
    | (if .type == "meal" or .type == "break" then "break" else period end) as $class
    | if .rain_plan then
        "<article class=\"segment \($class) has-rain\" id=\"seg-\($id)\">\n"
        + "<div class=\"plan plan-sun\">\n"
        + segment_body($travelers; "<span class=\"badge badge-rain\">\(t($loc; "badge_has_rain") | esc)</span>"; $loc)
        + "\n</div>\n<div class=\"plan plan-rain\">\n"
        + (.rain_plan | .time //= $segment.time | .type //= $segment.type
            | segment_body($travelers; "<span class=\"badge badge-rain-on\">\(t($loc; "badge_rain_on") | esc)</span>"; $loc))
        + "\n</div>\n</article>"
      else
        "<article class=\"segment \($class)\" id=\"seg-\($id)\">\n\(segment_body($travelers; ""; $loc))\n</article>"
      end;

def change_html($loc):
    "<div class=\"callout callout-fix\"><span class=\"callout-title\">\(t($loc; "change_title") | esc)</span>"
    + "<p><strong>\(.title // "" | esc)</strong></p>"
    + (if .detail then "<p>\(.detail | esc)</p>" else "" end)
    + "</div>";

def constraint_html($loc):
    "<div class=\"callout callout-time\"><span class=\"callout-title\">\(t($loc; "constraint_title") | esc)</span>"
    + "<p>\(constraint_text($loc; board(.time // "")))\(if .description then "\(t($loc; "pipe_sep") | esc)\(.description | esc)" else "" end)</p></div>";

def weather_html($loc):
    .weather as $weather
    | if $weather == null then empty else
        "<div class=\"weather\">"
        + "<span class=\"weather-summary\">🌦️ \($weather.summary // "" | esc)</span>"
        + (if $weather.temperature then "<span>\($weather.temperature | esc)</span>" else "" end)
        + (if $weather.rain_chance != null then "<span>\(fmt($loc; "rain_chance"; { pct: ($weather.rain_chance | esc) }))</span>" else "" end)
        + (if $weather.source then "<small>\(fmt($loc; "weather_source"; { source: ($weather.source | esc) }))\(if $weather.checked_at then fmt($loc; "weather_checked"; { date: ($weather.checked_at | esc) }) else "" end)</small>" else "" end)
        + "</div>"
      end;

def day_panel($trip; $loc):
    . as $day
    | [
        "<section class=\"day-panel\" id=\"day-\(.day | esc)\" role=\"tabpanel\" aria-labelledby=\"tab-day-\(.day | esc)\">",
        "<div class=\"day-header\"><span class=\"day-badge\">Day \(.day | esc)</span>"
            + "<h2 class=\"day-title\">\(.title // "Day \(.day)" | esc)</h2>"
            + (if .date then "<span class=\"day-date\">\(.date | short_date($loc) | esc)</span>" else "" end)
            + "</div>",
        weather_html($loc),
        ($trip.changes[] | select(.day == $day.day) | change_html($loc)),
        ($trip.constraints[] | select(.day == $day.day) | constraint_html($loc)),
        (.segments | to_entries[] | .key as $index | .value | segment_html($trip.travelers; "d\($day.day)-\($index + 1)"; $loc)),
        (if .travel_notes then "<p class=\"travel-time\">🚗 \(.travel_notes | esc)</p>" else empty end),
        "</section>"
      ]
    | lines_html;

def day_tab($loc):
    "<button type=\"button\" class=\"day-tab\" role=\"tab\" id=\"tab-day-\(.day | esc)\" data-target=\"day-\(.day | esc)\" aria-controls=\"day-\(.day | esc)\">"
    + "<span>Day \(.day | esc)</span>"
    + (if .date then "<small>\(.date | tab_date($loc) | esc)</small>" else "" end)
    + "</button>";

def overview_html($trip; $loc):
    [
        ($trip.changes[] | select(.day == null) | change_html($loc)),
        (if ($trip.travelers | length) > 0 then
            "<section class=\"info-card\"><h2>👨‍👩‍👧 \(t($loc; "section_travelers") | esc)</h2><ul class=\"traveler-list\">"
            + ([$trip.travelers[]
                | "<li class=\"member-\(.color | esc)\">\(member_chip)"
                  + (if .profile then "<p>\(.profile | esc)</p>" else "" end)
                  + (if (.interests // []) | length > 0 then "<p>\(t($loc; "label_interests") | esc)\(t($loc; "colon") | esc)\(.interests | join(t($loc; "list_sep")) | esc)</p>" else "" end)
                  + (if (.needs // []) | length > 0 then "<p>\(t($loc; "label_needs") | esc)\(t($loc; "colon") | esc)\(.needs | join(t($loc; "list_sep")) | esc)</p>" else "" end)
                  + "</li>"] | join(""))
            + "</ul></section>"
         else empty end),
        (if ($trip.lodging | length) > 0 then
            "<section class=\"info-card\"><h2>🏨 \(t($loc; "section_lodging") | esc)</h2>"
            + ([$trip.lodging[]
                | "<article class=\"lodging\"><h3>\(.name // "" | esc)</h3>"
                  + (if (.nights // []) | length > 0 then "<p>\(fmt($loc; "lodging_nights"; { nights: (.nights | map(tostring) | join(t($loc; "list_sep")) | esc) }))</p>" else "" end)
                  + (if .check_in or .check_out then
                        "<p>" + ([(.check_in | select(.) | fmt($loc; "check_in"; { time: board(.) })), (.check_out | select(.) | fmt($loc; "check_out"; { time: board(.) }))] | join(t($loc; "check_sep_html"))) + "</p>"
                     else "" end)
                  + (if .address then "<p>📍 \(.address | esc)</p>" else "" end)
                  + (if .parking then "<p>🅿️ \(.parking | esc)</p>" else "" end)
                  + (if (.notes // []) | length > 0 then "<ul>\([.notes[] | "<li>\(esc)</li>"] | join(""))</ul>" else "" end)
                  + ([links_html($loc)] | join(""))
                  + "</article>"] | join(""))
            + "</section>"
         else empty end),
        (if ($trip.constraints | length) > 0 then
            "<section class=\"info-card\"><h2>⏰ \(t($loc; "section_constraints") | esc)</h2><ul class=\"constraint-list\">"
            + ([$trip.constraints[]
                | "<li><span class=\"day-badge\">Day \(.day | esc)</span>\(constraint_text($loc; board(.time // "")))\(if .description then "\(t($loc; "pipe_sep") | esc)\(.description | esc)" else "" end)</li>"] | join(""))
            + "</ul></section>"
         else empty end)
    ]
    | lines_html;

normalize
| . as $trip
| locale_id as $loc
| themes[theme_id] as $theme
| (.summary.notes // t($loc; "default_tips_html")) as $tips
| {
    LANG: (t($loc; "html_lang") | esc),
    STYLES: $css,
    THEME: theme_id,
    THEME_TOKENS: theme_css($theme),
    THEME_COLOR_LIGHT: $theme.chrome[0],
    THEME_COLOR_DARK: $theme.chrome[1],
    TRIP_NAME: (.trip.name | esc),
    TRIP_NAME_JSON: (.trip.name | js),
    DATE_JSON: (.trip.date // "" | js),
    I18N_JSON: (t($loc; "js") | js),
    TRIP_META: (
        [
            (.trip.duration_days | trip_days_text($loc)),
            (.trip.date | select(present) | short_date($loc)),
            (.trip.starting_point | select(present) | fmt($loc; "depart_from"; { place: . })),
            (.trip.transportation | select(present))
        ] | join(" · ") | esc
    ),
    TRAVELER_LEGEND: (
        if (.travelers | length) > 0 then
            "<ul class=\"legend\">\([.travelers[] | "<li class=\"member-\(.color | esc)\">\(member_chip)</li>"] | join(""))</ul>"
        else "" end
    ),
    NAV_ARIA: (t($loc; "nav_aria") | esc),
    LAYOUT_ARIA: (t($loc; "layout_aria") | esc),
    LAYOUT_LIST: (t($loc; "layout_list") | esc),
    LAYOUT_MAP: (t($loc; "layout_map") | esc),
    DAY_TABS: (
        ["<button type=\"button\" class=\"day-tab map-only\" role=\"tab\" id=\"tab-overview\" data-target=\"overview\" aria-controls=\"route-map\"><span>\(t($loc; "tab_overview_title") | esc)</span><small>\(t($loc; "tab_overview_sub") | esc)</small></button>",
         (.itinerary[] | day_tab($loc)),
         "<button type=\"button\" class=\"day-tab\" role=\"tab\" id=\"tab-info\" data-target=\"info\" aria-controls=\"info\"><span>\(t($loc; "tab_info_title") | esc)</span><small>\(t($loc; "tab_info_sub") | esc)</small></button>"]
        | join("\n")
    ),
    PLAN_TOGGLE: (
        if has_rain_plans then
            "<div class=\"plan-toggle\" role=\"group\" aria-label=\"\(t($loc; "plan_toggle_aria") | esc)\">"
            + "<button type=\"button\" class=\"plan-btn\" data-plan=\"sun\" aria-pressed=\"true\">\(t($loc; "plan_sun") | esc)</button>"
            + "<button type=\"button\" class=\"plan-btn\" data-plan=\"rain\" aria-pressed=\"false\">\(t($loc; "plan_rain") | esc)</button>"
            + "</div>"
        else "" end
    ),
    DAY_PANELS: ([.itinerary[] | day_panel($trip; $loc)] | join("\n\n")),
    ROUTE_MAP: route_map_html($trip; $loc),
    INFO_BADGE: (t($loc; "info_badge") | esc),
    INFO_TITLE: (t($loc; "info_title") | esc),
    OVERVIEW: overview_html($trip; $loc),
    TIPS_TITLE: (t($loc; "section_tips") | esc),
    TRAVEL_TIPS: ([$tips[] | "<li>\(esc)</li>"] | join("\n")),
    BTN_COPY: (t($loc; "btn_copy") | esc),
    BTN_SHARE: (t($loc; "btn_share") | esc),
    FOOTER_TEXT: (t($loc; "footer_text") | esc)
  } as $vars
| $tpl | gsub("\\{\\{(?<key>[A-Z0-9_]+)\\}\\}"; $vars[.key] // "{{\(.key)}}")
JQ
)

list_themes() {
    local loc="${1:-zh-TW}"
    itinerary_jq -nr --arg loc "$loc" '
        include "themes";
        include "i18n";
        resolve_locale($loc) as $l
        | themes | to_entries[]
        | "\(.key)\t\(.value.labels[$l] // .value.label)\t\(.value.fits_i18n[$l] // .value.fits)"
    '
}

list_locales() {
    itinerary_jq -nr 'include "i18n"; locale_ids[]'
}

usage() {
    echo "Usage: $0 [input.json] [output.html] [template_dir]"
    echo "       $0 --themes [locale]"
    echo "       $0 --locales"
    echo ""
    echo "Arguments:"
    echo "  input.json    Itinerary JSON file (default: stdin)"
    echo "  output.html   Output HTML file (default: stdout)"
    echo "  template_dir  Directory containing html-template.html and style.css (default: assets/)"
    echo ""
    echo "Input JSON follows the schema in references/output-formats.md."
    echo "trip.locale picks the output language (zh-TW, en, ja, ko); --locales lists them."
    echo "trip.theme picks the color theme; --themes [locale] lists them (id, name, suited trips)."
    echo "Run format-json.sh first to see warnings about the itinerary."
    echo ""
    echo "Examples:"
    echo "  $0 itinerary.json plan.html"
    echo "  $0 itinerary.json plan.html ./assets"
    echo "  cat itinerary.json | $0 > plan.html"
}

main() {
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
        usage
        exit 0
    fi

    if [[ "${1:-}" == "--themes" ]]; then
        require_jq
        list_themes "${2:-zh-TW}"
        exit 0
    fi

    if [[ "${1:-}" == "--locales" ]]; then
        require_jq
        list_locales
        exit 0
    fi

    require_jq

    local template="$TEMPLATE_DIR/html-template.html"
    local stylesheet="$TEMPLATE_DIR/style.css"
    [[ -f "$template" ]] || die "template not found: $template"
    [[ -f "$stylesheet" ]] || die "stylesheet not found: $stylesheet"

    local input_data
    input_data=$(read_input "$INPUT_FILE")

    printf '%s' "$input_data" \
        | itinerary_jq -j --rawfile tpl "$template" --rawfile css "$stylesheet" "$JQ_PROGRAM" \
        > "$OUTPUT_FILE"
}

main "$@"
