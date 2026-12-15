# Travel Plan - shared jq helpers for the itinerary JSON schema
# (references/output-formats.md). Loaded with: jq -L scripts/lib 'include "itinerary"; ...'

include "themes";
include "i18n";

def schema_version: "1.2.0";
def segment_types: ["attraction", "break", "meal", "travel", "optional"];
def constraint_types: ["depart_after", "arrive_by", "other"];
def traveler_colors: ["rose", "blue", "cyan", "violet", "amber", "green", "orange", "slate"];

# ---- encoding -------------------------------------------------------------

def esc: tostring | @html;

# JSON string literal that is safe inside <script>
def js: tojson | gsub("<"; "\\u003c");

def present: . != null and . != "" and . != [] and . != {};

def is_safe_url: type == "string" and test("^https?://");

def safe_url: select(is_safe_url);

def is_date: type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}$");

# ---- time -----------------------------------------------------------------

def is_hhmm: type == "string" and test("^([01][0-9]|2[0-3]):[0-5][0-9]$");

def minutes_of_day: if is_hhmm then (split(":") | (.[0] | tonumber) * 60 + (.[1] | tonumber)) else null end;

def duration_text($loc):
    if type != "number" then null
    elif . >= 60 and (. % 60) > 0 then fmt($loc; "duration_hm"; { h: (. / 60 | floor), m: (. % 60) })
    elif . >= 60 then fmt($loc; "duration_h"; { h: (. / 60 | floor) })
    else fmt($loc; "duration_m"; { m: . })
    end;

def duration_text_short($loc):
    if type != "number" then null
    elif . >= 60 and (. % 60) > 0 then fmt($loc; "duration_hm"; { h: (. / 60 | floor), m: (. % 60) })
    elif . >= 60 then fmt($loc; "duration_h"; { h: (. / 60 | floor) })
    else fmt($loc; "duration_m_short"; { m: . })
    end;

def duration_text: duration_text(default_locale);

def approx_duration($loc):
    duration_text($loc) | select(.) | fmt($loc; "approx_duration"; { dur: . });

def period:
    ((.time | minutes_of_day) // 0) as $m
    | if $m >= 17 * 60 then "evening" elif $m >= 12 * 60 then "afternoon" else "morning" end;

def short_date($loc):
    . as $date
    | try (
        (strptime("%Y-%m-%d") | mktime | gmtime | strftime("%w") | tonumber) as $w
        | (t($loc; "weekdays")[$w]) as $wd
        | ($date[5:7] | ltrimstr("0")) as $m
        | ($date[8:10] | ltrimstr("0")) as $d
        | if $loc == "en" then
            (["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][($m | tonumber) - 1]) as $mon
            | "\($mon) \($d) (\($wd))"
          elif $loc == "ko" then
            "\($m)/\($d) (\($wd))"
          else
            "\($m)/\($d)（\($wd)）"
          end
      ) catch $date;

def short_date: short_date(default_locale);

# Compact date for day tabs
def tab_date($loc):
    . as $date
    | try (
        (strptime("%Y-%m-%d") | mktime | gmtime | strftime("%w") | tonumber) as $w
        | (t($loc; "weekdays")[$w]) as $wd
        | ($date[5:7] | ltrimstr("0")) as $m
        | ($date[8:10] | ltrimstr("0")) as $d
        | "\($m)/\($d) \($wd)"
      ) catch $date;

def tab_date: tab_date(default_locale);

# ---- labels ---------------------------------------------------------------

# [label, css class]
def type_tag($loc):
    (.type // "") as $tp
    | {
        attraction: [t($loc; "type_attraction"), "tag-attraction"],
        meal: [t($loc; "type_meal"), "tag-meal"],
        break: [t($loc; "type_break"), "tag-break"],
        travel: [t($loc; "type_travel"), "tag-travel"],
        optional: [t($loc; "type_optional"), "tag-optional"]
      }[$tp];

def type_tag: type_tag(default_locale);

def mode_label($loc):
    (. // "") as $m
    | {
        drive: t($loc; "mode_drive"),
        mrt: t($loc; "mode_mrt"),
        bus: t($loc; "mode_bus"),
        train: t($loc; "mode_train"),
        hsr: t($loc; "mode_hsr"),
        taxi: t($loc; "mode_taxi"),
        rideshare: t($loc; "mode_rideshare"),
        walk: t($loc; "mode_walk")
      }[$m] // .;

def mode_label: mode_label(default_locale);

def travel_mode:
    if IN("mrt", "bus", "train", "hsr") then "transit"
    elif . == "walk" then "walking"
    else "driving"
    end;

# A line is "BL" or {"code": "G", "name": "Ginza Line"}.
# For non-Taipei rail systems, pass {"code": "...", "name": "..."} to avoid code collisions.
def line_code: (if type == "object" then .code else . end) // "" | tostring | ascii_upcase | gsub("[^A-Z0-9]"; "");

def line_name($loc):
    if type == "object" and .name then .name
    else
        line_code as $code
        | {
            "zh-TW": { BL: "板南線", R: "淡水信義線", G: "松山新店線", O: "中和新蘆線", BR: "文湖線", Y: "環狀線", A: "機場捷運", V: "淡海輕軌", K: "安坑輕軌" },
            "en":    { BL: "Bannan Line", R: "Tamsui-Xinyi Line", G: "Songshan-Xindian Line", O: "Zhonghe-Xinlu Line", BR: "Wenhu Line", Y: "Circular Line", A: "Airport MRT", V: "Danhai LRT", K: "Ankeng LRT" },
            "ja":    { BL: "板南線", R: "淡水信義線", G: "松山新店線", O: "中和新蘆線", BR: "文湖線", Y: "環状線", A: "空港MRT", V: "淡海ライトレール", K: "安坑ライトレール" },
            "ko":    { BL: "반난선", R: "단수이신이선", G: "쑹산신뎬선", O: "중허신루선", BR: "원후선", Y: "환상선", A: "공항철도", V: "단하이 경전철", K: "안컹 경전철" }
          }[$loc][$code] // $code
    end;

def line_name: line_name(default_locale);

def constraint_text($loc; $time_str):
    (.kind // "other") as $k
    | if $k == "depart_after" then fmt($loc; "constraint_depart_after"; { time: $time_str })
      elif $k == "arrive_by" then fmt($loc; "constraint_arrive_by"; { time: $time_str })
      else fmt($loc; "constraint_other"; { time: $time_str })
      end;

def trip_days_text($loc):
    if . == 1 then fmt($loc; "trip_days_one"; { n: . })
    else fmt($loc; "trip_days_many"; { n: . })
    end;

def member_label: [.emoji, .label] | map(select(present)) | join(" ");

# ---- maps -----------------------------------------------------------------

def place_query:
    if (.coordinates.lat | type) == "number" and (.coordinates.lng | type) == "number" then
        "\(.coordinates.lat),\(.coordinates.lng)"
    else
        .address // .name
    end;

def map_url_for:
    (.map_url | safe_url)
    // (place_query | select(present) | "https://www.google.com/maps/search/?api=1&query=\(@uri)");

# Directions to this segment; origin/waypoints pin the route (e.g. a service area on the chosen freeway)
def directions_url_for:
    . as $segment
    | (.transit // {}) as $transit
    | ($transit.waypoints // []) as $waypoints
    | if ($transit.map_url | is_safe_url) then $transit.map_url
      elif $transit.origin or ($waypoints | length) > 0 then
          "https://www.google.com/maps/dir/?api=1"
          + (if $transit.origin then "&origin=\($transit.origin | @uri)" else "" end)
          + "&destination=\($segment | place_query | @uri)"
          + (if ($waypoints | length) > 0 then "&waypoints=\($waypoints | join("|") | @uri)" else "" end)
          + "&travelmode=\($transit.mode | travel_mode)"
      else empty
      end;

# ---- normalize & lint -----------------------------------------------------

def normalize:
    resolve_locale(.trip.locale) as $loc
    | .meta = ((.meta // {}) + { generator: "travel-plan-agent", version: schema_version })
    | .trip = ({ name: t($loc; "default_trip_name") } + (.trip // {}))
    | .itinerary = [
        (.itinerary // []) | to_entries[]
        | .value + { day: (.value.day // (.key + 1)), segments: (.value.segments // []) }
      ]
    | .trip.duration_days = (.trip.duration_days // ([.itinerary[]] | length | select(. > 0)) // 1)
    | .travelers = [
        (.travelers // []) | to_entries[]
        | .value + { color: (.value.color // traveler_colors[.key % (traveler_colors | length)]) }
      ]
    | .lodging = (.lodging // [])
    | .constraints = (.constraints // [])
    | .changes = (.changes // [])
    | .assumptions = (.assumptions // [])
    | .decisions = (.decisions // []);

def has_rain_plans: [.itinerary[]?.segments[]? | select(.rain_plan)] | length > 0;

def summarize:
    [.itinerary[].segments[]] as $segments
    | {
        total_attractions: ([$segments[] | select(.type == "attraction")] | length),
        total_estimated_hours: (([$segments[] | .duration_minutes // 0] | add // 0) / 6 | round / 10),
        rest_stops_recommended: ([$segments[] | select(.type == "break" or .type == "meal")] | length)
      } + (.summary // {});

# Human-readable semantic problems for an itinerary; an empty array means clean.
# Draft mode prints these as warnings; strict mode treats them as blocking errors.
def lint:
    . as $raw
    | normalize
    | [.travelers[].id | select(present)] as $ids
    | (.itinerary | map({ key: (.day | tostring), value: .segments }) | from_entries) as $days
    | (
        def source_checks($where):
            (.sources // [])[]
            | (if (.url | is_safe_url | not) then "\($where): sources 需要 http(s) 網址" else empty end),
              (if .checked_at != null and (.checked_at | is_date | not) then "\($where): sources.checked_at 必須是 YYYY-MM-DD" else empty end);
        def check_segment($where):
            (if (.time | is_hhmm | not) then "\($where): time 必須是 HH:MM" else empty end),
            (if (.type | IN(segment_types[]) | not) then "\($where): type 必須是 \(segment_types | join(" / "))" else empty end),
            (if (.name | present | not) then "\($where): name 不可空白" else empty end),
            (if .duration_minutes != null and ((.duration_minutes | type) != "number" or .duration_minutes < 0) then "\($where): duration_minutes 必須是非負數" else empty end),
            (if .buffer_minutes != null and ((.buffer_minutes | type) != "number" or .buffer_minutes < 0) then "\($where): buffer_minutes 必須是非負數" else empty end),
            (if .transit.duration_minutes != null and ((.transit.duration_minutes | type) != "number" or .transit.duration_minutes < 0) then "\($where): transit.duration_minutes 必須是非負數" else empty end),
            ((.highlights // {}) | keys[] | select(IN($ids[]) | not) | "\($where): highlights 的「\(.)」不在 travelers 裡"),
            source_checks($where),
            (if (.transit.call_at != null) and (.transit.call_at | is_hhmm | not) then "\($where): transit.call_at 必須是 HH:MM" else empty end);
        [
          (if (($raw.trip.name // "") | present | not) then "trip.name 不可空白" else empty end),
          (if (.itinerary | length) == 0 then "itinerary 至少需要一天" else empty end),
          (if .trip.locale != null and (.trip.locale | IN(locale_ids[]) | not) then "trip.locale 必須是 \(locale_ids | join(" / "))" else empty end),
          (if .trip.theme != null and (.trip.theme | IN(theme_ids[]) | not) then "trip.theme 必須是 \(theme_ids | join(" / "))" else empty end),
          (if .trip.duration_days != (.itinerary | length) then "trip.duration_days 與 itinerary 天數不一致" else empty end),
          ([.travelers[].id | select(present)] | group_by(.)[] | select(length > 1) | "travelers.id 重複：「\(.[0])」"),
          ([.itinerary[].day] | group_by(.)[] | select(length > 1) | "itinerary.day 重複：Day \(.[0])"),
          (
            .itinerary[] | .day as $day
            | .segments | to_entries[]
            | "Day \($day) 第 \(.key + 1) 項「\(.value.name // "")」" as $where
            | .value as $segment
            | ($segment | check_segment($where)),
              ($segment | select(.rain_plan)
                | ({ time: $segment.time, type: $segment.type } + .rain_plan)
                | check_segment("\($where) 的雨備")),
              ($segment | select(.rain_plan)
                | .rain_plan
                | if (.reason | present | not) then "\($where) 的 rain_plan.reason 不可空白" else empty end)
          ),
          (
            .itinerary[] | .day as $day
            | [.segments[] | .time | minutes_of_day] as $times
            | range(1; $times | length)
            | select($times[.] != null and $times[. - 1] != null and $times[.] < $times[. - 1])
            | "Day \($day) 第 \(. + 1) 項的時間早於前一項"
          ),
          (
            .constraints[]
            | . as $constraint
            | ($days[.day | tostring] // null) as $segments
            | if $segments == null then "constraints: Day \(.day) 不在 itinerary 裡"
              elif (.time | is_hhmm | not) then "constraints: Day \(.day) 的 time 必須是 HH:MM"
              elif (.kind | IN(constraint_types[]) | not) then "constraints: kind 必須是 \(constraint_types | join(" / "))"
              elif .kind == "arrive_by" and ($segments | length) > 0
                   and (($segments | last | .time | minutes_of_day) // 0) > (.time | minutes_of_day) then
                  "Day \(.day) 最後一項 \($segments | last | .time) 晚於截止時間 \(.time)（\(.description // "arrive_by")）"
              elif .kind == "depart_after" and ($segments | length) > 0
                   and (($segments | first | .time | minutes_of_day) // 1440) < (.time | minutes_of_day) then
                  "Day \(.day) 第一項 \($segments | first | .time) 早於可出發時間 \(.time)（\(.description // "depart_after")）"
              else empty
              end
          ),
          (
            .itinerary[] | select(.weather)
            | if .weather.source == null or .weather.checked_at == null then
                "Day \(.day) 的 weather 需要 source 與 checked_at"
              elif (.weather.checked_at | is_date | not) then
                "Day \(.day) 的 weather.checked_at 必須是 YYYY-MM-DD"
              else empty end
          )
        ]
      );

def to_verify_count: [.. | objects | select(has("to_verify")) | .to_verify | select(present)] | length;
