# Travel Plan - color themes for the Mobile HTML.
# The single source for theme colors: format-html.sh injects the chosen theme's tokens
# into the page, and validate.sh checks every theme's contrast from this same table.
# Only brand accents vary. Segment types, transit lines, travelers and warnings keep fixed
# colors because they carry meaning.
#
#   strong   white text on it (selected tab, header, primary button) and text on white
#   header   header gradient stops; white text on both
#   accent   decorative only (evening card edge, bullets, focused lane outline)
#   on_dark  text and border of the secondary button in dark mode
#   chrome   browser theme-color for [light, dark]

def default_theme: "coral";

def themes: {
    coral: {
        label: "珊瑚紅", fits: "城市漫遊、親子、美食（預設）",
        labels: { "zh-TW": "珊瑚紅", "en": "Coral", "ja": "コーラル", "ko": "코랄" },
        fits_i18n: {
            "zh-TW": "城市漫遊、親子、美食（預設）",
            "en": "City walks, family, food (default)",
            "ja": "街歩き・家族旅行・グルメ（デフォルト）",
            "ko": "도시 산책, 가족 여행, 미식 (기본)"
        },
        accent: "#FF6B6B", strong: "#D14343", header: ["#C53A3A", "#D14343"],
        on_dark: "#FF8A8A", chrome: ["#FF6B6B", "#C53A3A"]
    },
    ocean: {
        label: "海洋藍", fits: "海邊、離島、水族館、夏季",
        labels: { "zh-TW": "海洋藍", "en": "Ocean Blue", "ja": "オーシャンブルー", "ko": "오션 블루" },
        fits_i18n: {
            "zh-TW": "海邊、離島、水族館、夏季",
            "en": "Coast, islands, aquariums, summer",
            "ja": "海辺・離島・水族館・夏",
            "ko": "해변, 섬, 아쿠아리움, 여름"
        },
        accent: "#3B9EDB", strong: "#1F65B0", header: ["#17599E", "#1F65B0"],
        on_dark: "#7CC0F5", chrome: ["#1F65B0", "#17599E"]
    },
    forest: {
        label: "森林綠", fits: "山林、步道、茶園、森林遊樂區",
        labels: { "zh-TW": "森林綠", "en": "Forest Green", "ja": "フォレストグリーン", "ko": "포레스트 그린" },
        fits_i18n: {
            "zh-TW": "山林、步道、茶園、森林遊樂區",
            "en": "Mountains, trails, tea plantations, nature",
            "ja": "山林・ハイキング・茶畑・自然公園",
            "ko": "산림, 트레일, 다원, 자연 공원"
        },
        accent: "#5BAA6A", strong: "#2F7A3E", header: ["#276A35", "#2F7A3E"],
        on_dark: "#86D19A", chrome: ["#2F7A3E", "#276A35"]
    },
    amber: {
        label: "暖琥珀", fits: "溫泉、秋冬、老街古蹟、咖啡",
        labels: { "zh-TW": "暖琥珀", "en": "Warm Amber", "ja": "ウォームアンバー", "ko": "웜 앰버" },
        fits_i18n: {
            "zh-TW": "溫泉、秋冬、老街古蹟、咖啡",
            "en": "Hot springs, autumn/winter, historic streets, cafes",
            "ja": "温泉・秋冬・古い町並み・カフェ",
            "ko": "온천, 가을/겨울, 옛 거리, 카페"
        },
        accent: "#F0A04B", strong: "#A65A10", header: ["#924E0D", "#A65A10"],
        on_dark: "#F8BB6E", chrome: ["#A65A10", "#924E0D"]
    },
    festival: {
        label: "節慶紫", fits: "夜市、燈會、節慶、夜間活動",
        labels: { "zh-TW": "節慶紫", "en": "Festival Purple", "ja": "フェスティバルパープル", "ko": "페스티벌 퍼플" },
        fits_i18n: {
            "zh-TW": "夜市、燈會、節慶、夜間活動",
            "en": "Night markets, lantern festivals, nightlife",
            "ja": "夜市・ランタン祭り・イベント・夜の散策",
            "ko": "야시장, 등불 축제, 페스티벌, 야간 활동"
        },
        accent: "#B36BE0", strong: "#8A3FB8", header: ["#7A33A6", "#8A3FB8"],
        on_dark: "#CFA2F2", chrome: ["#8A3FB8", "#7A33A6"]
    }
};

def theme_ids: themes | keys_unsorted;

# Theme id for a normalized itinerary; unknown ids fall back to the default
def theme_id: (.trip.theme // default_theme) as $id | if themes[$id] then $id else default_theme end;

def theme_css($theme):
    ":root {\n"
    + "    --primary: \($theme.accent);\n"
    + "    --primary-strong: \($theme.strong);\n"
    + "    --primary-on-dark: \($theme.on_dark);\n"
    + "    --gradient-primary: linear-gradient(135deg, \($theme.header[0]) 0%, \($theme.header[1]) 100%);\n"
    + "}";

# ---- contrast (WCAG relative luminance) ------------------------------------

def rl_channel: if . <= 0.04045 then . / 12.92 else pow((. + 0.055) / 1.055; 2.4) end;

def rl_hex_byte: ascii_downcase | explode | map(if . >= 97 then . - 87 else . - 48 end) | .[0] * 16 + .[1];

def luminance: ltrimstr("#") | [.[0:2], .[2:4], .[4:6]] | map(rl_hex_byte / 255 | rl_channel) | 0.2126 * .[0] + 0.7152 * .[1] + 0.0722 * .[2];

def contrast($a; $b): [($a | luminance), ($b | luminance)] | sort | (.[1] + 0.05) / (.[0] + 0.05);

# Failed checks for every theme as "id: what (ratio)"; empty means all pass.
# Surfaces match style.css: white surface in light mode, #1B2436 in dark mode.
def theme_contrast_failures:
    themes | to_entries[]
    | .key as $id | .value as $t
    | (
        ["白字 / strong", "#FFFFFF", $t.strong],
        ["白字 / 頁首漸層起點", "#FFFFFF", $t.header[0]],
        ["白字 / 頁首漸層終點", "#FFFFFF", $t.header[1]],
        ["深色模式按鈕文字", $t.on_dark, "#1B2436"]
      )
    | contrast(.[1]; .[2]) as $ratio
    | select($ratio < 4.5)
    | "\($id): \(.[0]) \($ratio * 100 | floor / 100):1"
    ;
