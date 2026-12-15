#!/bin/bash
# Travel Plan - Markdown Output Formatter
# Renders itinerary JSON (schema: references/output-formats.md) as a printable Markdown document

set -euo pipefail

INPUT_FILE="${1:-/dev/stdin}"
OUTPUT_FILE="${2:-/dev/stdout}"

source "$(dirname "$0")/lib/common.sh"

JQ_PROGRAM=$(cat << 'JQ'
include "itinerary";
include "i18n";

# Table cells: escape pipes, keep line breaks as <br>
def cell: tostring | gsub("\\|"; "\\|") | gsub("\n"; "<br>");

def bucket: ((.time | minutes_of_day) // 0) as $m | if $m < 11 * 60 then 0 elif $m < 14 * 60 then 1 else 2 end;

def bucket_title($loc): t($loc; "md_buckets")[.];

def transit_text($loc):
    .transit as $transit
    | select($transit)
    | [
        ($transit.mode | select(.) | mode_label($loc)),
        ([($transit.lines // [])[] | line_name($loc)] | select(length > 0) | join("→")),
        ($transit.duration_minutes | approx_duration($loc)),
        $transit.summary,
        ($transit.call_at | select(.) | fmt($loc; "call_at"; { time: . }))
      ]
    | map(select(present)) | join(t($loc; "pipe_sep"));

def details($travelers; $loc):
    . as $segment
    | [
        .notes,
        (transit_text($loc)),
        ((.tips // []) | select(length > 0) | "・" + join("<br>・")),
        (.buffer_minutes | duration_text($loc) | select(.) |
            if $segment.buffer_notes then
                fmt($loc; "buffer_text_notes"; { dur: ., notes: $segment.buffer_notes })
            else
                fmt($loc; "buffer_text"; { dur: . })
            end),
        ($travelers[] | select($segment.highlights[.id]? != null) | "\(member_label)\(t($loc; "colon"))\($segment.highlights[.id])"),
        (.to_verify | select(present) | "\(t($loc; "to_verify_prefix"))\(.)"),
        (.reason | select(present) | "\(t($loc; "reason_prefix"))\(.)")
      ]
    | map(select(present)) | join("\n");

def segment_row($travelers; $with_rain; $loc):
    [
        (.time // ""),
        ((type_tag($loc) | select(.) | "\(.[0])\(t($loc; "pipe_sep"))") // "") + (.name // ""),
        details($travelers; $loc)
    ]
    + (if $with_rain then
        [ .rain_plan | if . then "**\(.name // "")**" + ([details($travelers; $loc)] | map(select(present) | "\n" + .) | join("")) else "—" end ]
       else [] end)
    | map(cell) | "| " + join(" | ") + " |";

def md_weather_line($loc):
    select(.)
    | "> 🌦️ \(.summary // "")"
      + (if .temperature then " · \(.temperature)" else "" end)
      + (if .rain_chance != null then " · \(fmt($loc; "rain_chance"; { pct: .rain_chance }))" else "" end)
      + (if .source then
            if .checked_at then
                fmt($loc; "md_weather_source_checked"; { source: .source, date: .checked_at })
            else
                fmt($loc; "md_weather_source"; { source: .source })
            end
         else "" end)
      + "\n";

def day_section($trip; $loc):
    . as $day
    | ([.segments[] | select(.rain_plan)] | length > 0) as $with_rain
    | [
        "## Day \(.day): \(.title // "Day \(.day)")\(if .date then " · \(.date | short_date($loc))" else "" end)",
        "",
        (.weather | md_weather_line($loc)),
        ($trip.changes[] | select(.day == $day.day) | "> \(fmt($loc; "md_change_prefix"; { title: (.title // "") }))\(if .detail then " — \(.detail)" else "" end)\n"),
        ($trip.constraints[] | select(.day == $day.day) | "> \(fmt($loc; "md_constraint_prefix"; { text: constraint_text($loc; .time // "") }))\(if .description then " — \(.description)" else "" end)\n"),
        (
            .segments | group_by(bucket)[]
            | "### \(.[0] | bucket | bucket_title($loc))",
              "| \(t($loc; "md_col_time")) | \(t($loc; "md_col_item")) | \(t($loc; "md_col_notes")) |\(if $with_rain then " \(t($loc; "md_col_rain")) |" else "" end)",
              "|------|------|------|\(if $with_rain then "------|" else "" end)",
              (.[] | segment_row($trip.travelers; $with_rain; $loc)),
              ""
        ),
        (.travel_notes | select(present) | "\(t($loc; "md_travel_notes"))\(.)\n"),
        (
            [.segments[] | (., .rain_plan // empty) | (.sources // [])[] | select(.url | is_safe_url)]
            | unique_by(.url)
            | select(length > 0)
            | "**\(t($loc; "section_sources"))**", (.[] | "- [\(.title // .url)](\(.url))\(if .checked_at then fmt($loc; "source_checked"; { date: .checked_at }) else "" end)"), ""
        ),
        "---",
        ""
      ]
    | join("\n");

normalize
| . as $trip
| locale_id as $loc
| (.summary.notes // t($loc; "default_tips_md")) as $tips
| [
    "# \(.trip.name)",
    "",
    "> " + ([
        (.trip.duration_days | trip_days_text($loc)),
        (.trip.date | select(present) | short_date($loc)),
        (.trip.starting_point | select(present) | fmt($loc; "depart_from"; { place: . })),
        (.trip.transportation | select(present))
      ] | join(" · ")),
    "",
    (select((.travelers | length) > 0)
        | "## \(t($loc; "section_travelers"))", "",
          "| \(t($loc; "md_col_member")) | \(t($loc; "md_col_profile")) | \(t($loc; "label_interests")) | \(t($loc; "label_needs")) |",
          "|------|------|------|------|",
          (.travelers[] | [member_label, (.profile // ""), ((.interests // []) | join(t($loc; "list_sep"))), ((.needs // []) | join(t($loc; "list_sep")))] | map(cell) | "| " + join(" | ") + " |"),
          ""),
    (select((.lodging | length) > 0)
        | "## \(t($loc; "section_lodging"))", "",
          (.lodging[]
            | "- **\(.name // "")**\(if (.nights // []) | length > 0 then " (\(fmt($loc; "lodging_nights"; { nights: (.nights | map(tostring) | join(t($loc; "list_sep"))) }))" + ")" else "" end)"
              + ([(.check_in | select(.) | fmt($loc; "check_in"; { time: . })), (.check_out | select(.) | fmt($loc; "check_out"; { time: . }))] | if length > 0 then "  " + join(t($loc; "check_sep_md")) else "" end),
              (.address | select(present) | "  - \(t($loc; "label_address"))\(t($loc; "colon"))\(.)"),
              (.parking | select(present) | "  - \(t($loc; "label_parking"))\(t($loc; "colon"))\(.)"),
              ((.notes // [])[] | "  - \(.)")),
          ""),
    (select((.constraints | length) > 0)
        | "## \(t($loc; "section_constraints"))", "",
          (.constraints[] | "- Day \(.day) \(constraint_text($loc; .time // ""))\(if .description then "\(t($loc; "colon"))\(.description)" else "" end)"),
          ""),
    (select([.changes[] | select(.day == null)] | length > 0)
        | "## \(t($loc; "section_changes"))", "",
          (.changes[] | select(.day == null) | "- ✅ **\(.title // "")**\(if .detail then "\(t($loc; "colon"))\(.detail)" else "" end)"),
          ""),
    "---",
    "",
    (.itinerary[] | day_section($trip; $loc)),
    "## \(t($loc; "section_tips"))",
    "",
    ($tips[] | "- \(.)"),
    "",
    "---",
    "",
    "*\(t($loc; "footer_text"))*",
    ""
  ]
| join("\n")
JQ
)

usage() {
    echo "Usage: $0 [input.json] [output.md]"
    echo ""
    echo "Arguments:"
    echo "  input.json   Itinerary JSON file (default: stdin)"
    echo "  output.md    Output Markdown file (default: stdout)"
    echo ""
    echo "Input JSON follows the schema in references/output-formats.md."
    echo "trip.locale picks the output language (zh-TW, en, ja, ko; default: zh-TW)."
    echo ""
    echo "Examples:"
    echo "  $0 itinerary.json plan.md"
    echo "  cat itinerary.json | $0 > plan.md"
}

main() {
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
        usage
        exit 0
    fi

    require_jq

    local input_data
    input_data=$(read_input "$INPUT_FILE")

    printf '%s' "$input_data" | itinerary_jq -j "$JQ_PROGRAM" > "$OUTPUT_FILE"
}

main "$@"
