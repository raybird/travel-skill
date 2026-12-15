# Travel Skills

[English](README.md) | **繁體中文** | [日本語](README.ja.md) | [한국어](README.ko.md)

這是一個專門為 AI Agent 設計的旅遊技能庫（Skill Library）。核心技能 `travel-plan` 提供一套可以被 Agent、CLI 與 CI 共用的可驗證、多語系（繁體中文／英文／日文／韓文）執行契約，適用於任意旅遊目的地，並內建台灣官方資料來源參考。

## 💡 常見使用情境（什麼時候用哪個技能？）

不知道該怎麼開口？直接用自然語言跟 Agent 說就行：

1. **規劃一趟「真的要帶出門用」的行程 → 自動觸發 `travel-plan`**
   > 「一家五口 10 月從台中去台北玩三天，爸爸開車、妹妹下午容易累，最後一天 17:30 前一定要回台中，幫我做有雨備的手機行程。」
   - 會產出**實用手機版 HTML**（大字體、Day 分頁、一鍵切晴天／雨備、泳道路線圖、Google Maps 導航按鈕），適合旅途中邊走邊查。

2. **旅途中或出發前臨時改行程 → 繼續用 `travel-plan`**
   > 「第二天下午氣象說會下大雨，幫我把戶外景點都換成室內，順便把晚餐提早半小時。」
   - Agent 只會改同一份 JSON 並自動記錄「修正重點」，再重新輸出 HTML / Markdown，不會改壞其他天的行程。

3. **想做一份「好看、好分享給旅伴」的精裝頁 → 觸發 `travel-editorial`**
   > 「幫我把這份台北行程做成秋日旅人手帳／雜誌風格的網頁，我要傳到家庭群組給大家看！」
   - 會吃剛剛驗證好的同一份 JSON，自由設計封面、插畫與版面，同時保證景點、時間、雨備與待確認提醒一個都不漏。

4. **幫外國朋友規劃台灣，或自己出國玩 → 四語系直接切換**
   > 「Plan a 4-day Kyoto autumn trip in English with train passes and rain backups.」
   > 「家族で台南2泊3日のグルメ旅を計画して、スマホ用HTMLで作って。」
   - 依對話語言自動輸出繁體中文、英文、日文或韓文版本，連日期格式、交通標籤與分享按鈕都會跟著在地化。

## 🗺️ Travel Plan

`skills/travel-plan` 目前為 **v1.5.0**。

它把旅遊規劃拆成固定流程：

```text
INGEST → RESEARCH → PLAN → VALIDATE → RENDER → COMPLETE
```

核心設計：

- **多語系輸出（`trip.locale`）**：支援繁體中文（`zh-TW`）、英文（`en`）、日文（`ja`）、韓文（`ko`），涵蓋 Mobile HTML、Markdown、路線圖、日期、時長與 UI 標籤（`format-html.sh --locales` 列出全部語系）。
- **通用目的地**：不限地區皆可規劃行程，目的地為台灣時優先參考內建的台灣官方資料來源（`references/taiwan-data-sources.md`）。
- **互動模式**：可像一般旅遊顧問一樣自然討論需求。
- **Batch 模式**：可由另一個 Agent、workflow 或 CI 直接給 JSON request，不依賴人工追問。
- **Canonical Request Schema**：`schemas/request.schema.json`。
- **Canonical Itinerary Schema**：`schemas/itinerary.schema.json`。
- **Stable Result Envelope**：`schemas/result.schema.json`，固定 `needs_input / needs_research / invalid / ready` 的機器回傳形狀。
- **單一資料來源**：Markdown、Mobile HTML、JSON 都由同一份 itinerary JSON 產生。
- **Deterministic normalization**：預設不偷偷寫入現在時間；同一輸入與 formatter 版本可得到相同 normalized JSON。
- **Strict validation**：final / batch 輸出可作為 CI publish gate。
- **Snapshot replay**：即時查證資料固定後，可以不重新上網就重播同一份行程。
- **Explicit assumptions / decisions**：batch default 與規劃選擇都可被追蹤，不靠隱藏假設。
- **來源與待確認**：營業時間、票價、天氣等外部資訊區分 confirmed evidence 與 `to_verify`。
- **家庭成員需求**：可針對每位成員記錄興趣、體力、行動需求與 segment highlights。
- **時間約束倒推**：支援 `depart_after` / `arrive_by`。
- **雨備與緩衝**：可記錄 queue、停車、叫車、入住與雨天替代方案。
- **清單／路線圖切換**：Mobile HTML 可切到參考 [archify](https://github.com/tt-a1i/archify) 泳道圖的路線圖版面，一天一條泳道、連線標交通方式與時間，點任一站看詳情。
- **配色主題**：模型依目的地與季節從 5 組驗證過對比度的主題（珊瑚紅、海洋藍、森林綠、暖琥珀、節慶紫）挑一組寫進 `trip.theme`，使用者也可以指定；`format-html.sh --themes [locale]` 列出全部主題。

## 🎨 Travel Editorial（創意展示版 HTML）

`skills/travel-editorial`（**v1.0.0**）是搭配 `travel-plan` 的獨立創意表現層技能：

- **共用單一資料來源**：吃 `travel-plan` 驗證通過的 canonical itinerary JSON，不捏造營業時間、票價或路線。
- **高自由度視覺表現**：依目的地、季節與旅伴自由創作雜誌風、旅人手帳、海島明信片等單檔 HTML，支援 `zh-TW` / `en` / `ja` / `ko`。
- **底線護欄驗證**：刻意不綁死版面與確定性，改以 `skills/travel-editorial/scripts/check-html.sh` 驗證事實完整性（景點、雨備、`to_verify`）、`<html lang>` 一致性、手機 RWD 與連結安全。

## 📂 專案結構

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

## 安裝

### 使用 Skill Linker

```bash
npx skill-linker --from https://github.com/raybird/travel-skill
```

或已下載到本機：

```bash
npx skill-linker ./travel-skills
```

Skill Linker 會偵測 `skills` 目錄並讓你選擇要安裝到哪個 Agent。

## 🚀 互動使用

例如：

> 「一家五口從台中去台北玩三天，最後一天 17:30 前一定要回台中，幫我做有雨備的手機行程。」

Agent 會依 `SKILL.md` 與 execution contract 收集需求、查證資料、建立 canonical itinerary（自動設定符合對話語言的 `trip.locale`）、驗證，再產生輸出。

## 🤖 Batch 使用

`examples/taipei-family-request.json` 示範完整 request。Batch agent 應依 `result.schema.json` 回傳穩定狀態：

```json
{
  "status": "ready",
  "request_id": "demo-taipei-family-2026-10",
  "itinerary": {}
}
```

若缺必要輸入，回傳 `needs_input` 與 `missing_fields`；外部資訊不足時回傳 `needs_research`；strict validation 未通過則回傳 `invalid` 與 `issues`。

## ⚙️ Reproducible Pipeline

### Draft

```bash
skills/travel-plan/scripts/format-json.sh \
  itinerary.json normalized.json
```

有 semantic 問題時會印 warning，但仍可繼續做互動草稿。

### Final / CI

```bash
skills/travel-plan/scripts/format-json.sh --strict \
  itinerary.json normalized.json

skills/travel-plan/scripts/format-html.sh \
  normalized.json itinerary.html

skills/travel-plan/scripts/format-markdown.sh \
  normalized.json itinerary.md
```

`--strict` 有 semantic 問題時會 exit `2`，並在驗證失敗時避免覆寫 publishable output。

### 固定 publication timestamp

如果需要 timestamp，又希望結果可 replay：

```bash
skills/travel-plan/scripts/format-json.sh --strict \
  --generated-at 2026-09-16T06:30:00Z \
  itinerary.json normalized.json
```

預設不會使用目前系統時間。`--stamp-now` 僅適合明確不要求 byte-reproducible 的發布流程。

## 🧪 驗證

```bash
bash skills/travel-plan/validate.sh
bash skills/travel-editorial/validate.sh
```

validator 會檢查：

- Skill / reference / schema 結構
- JSON schema 檔是否為合法 JSON
- golden example 是否通過 strict semantic validation
- 同一 canonical input 連跑兩次是否 byte-stable
- caller-controlled timestamp
- strict failure 是否阻止覆寫 output
- Markdown / HTML renderer 是否仍與 golden files 一致
- 路線圖每天一條泳道、每個 segment 一個節點，且都對得到清單卡片
- HTML escaping 與 unsafe URL 過濾
- 每組配色主題的文字對比 ≥ 4.5:1、schema 列舉與主題表一致、未知主題退回預設
- 四語系（`zh-TW` / `en` / `ja` / `ko`）翻譯 key 完整性、schema `locale` 列舉一致、`<html lang>` 正確輸出與未知語系退回預設

GitHub Actions 也會執行相同 validator。

## 即時資料與「可重複」的界線

天氣、營業時間、票價、交通與臨時休館本來就會改變，因此不能假裝「今天重新查網路」一定會得到與上次相同的結果。

本專案採用的界線是：

1. `live` research 可以取得最新資料；
2. 每個外部事實記錄來源與查證日期；
3. 一旦 canonical itinerary / evidence 固定，後面的 normalize、validate、render 必須 deterministic；
4. 要重播既有版本時使用 snapshot，不偷偷更新外部資料；
5. 要更新真實世界資訊時，視為新 revision，重新 research 並記錄 `changes`。

完整定義見 `skills/travel-plan/references/execution-contract.md`。

## 輸出範例

- `skills/travel-plan/examples/taipei-family-request.json`
- `skills/travel-plan/examples/taipei-family-3days.json`
- `skills/travel-plan/examples/taipei-family-3days.html`
- `skills/travel-plan/examples/taipei-family-3days.md`
- `skills/travel-plan/examples/pingtung-kenting-weekend-trip.md`

---

*Travel Skills Project — executable, testable, multilingual travel planning for AI Agents.*
