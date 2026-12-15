# Travel Skills

[English](README.md) | [繁體中文](README.zh-TW.md) | **日本語** | [한국어](README.ko.md)

AI Agent 向けに設計された旅行プランニング・スキルライブラリです。コアスキル `travel-plan` は単なるプロンプトではなく、Agent・CLI・CI で共有できる検証可能かつ多言語対応（`zh-TW` / `en` / `ja` / `ko`）の実行契約を提供します。世界中の目的地に対応し、台湾旅行向けの公式データソース参照も内蔵しています。

## 💡 こんなときに使えます（使い分けの目安）

普段の言葉でそのまま Agent に話しかけるだけで使えます：

1. **現地でスマホを見ながら使う実用的な行程表を作りたい → `travel-plan`**
   > 「家族 5 人で台北へ 3 日間旅行します。最終日は 17:30 までに戻りたいです。雨天プラン付きのスマホ用 HTML 行程表を作ってください。」
   - オフラインでも開ける**実用モバイル HTML**（日別タブ、晴れ／雨天切替、ルート図、Google Maps リンク付き）を出力します。

2. **出発前や旅行中に予定を微調整したい → `travel-plan`**
   > 「2 日目の午後は大雨予報なので、屋外スポットを屋内プランに差し替えて、夕食を 30 分早めて。」
   - 同じ Canonical JSON だけを更新して変更履歴を残し、他の日程を崩さずに再出力します。

3. **同行者にシェアしたくなるおしゃれな展示ページを作りたい → `travel-editorial`**
   > 「この行程を、秋の旅ノート・雑誌特集みたいなデザインの Web ページにして家族グループに送りたい！」
   - 検証済みの同じ JSON をもとに、表紙やレイアウトを自由にデザインしつつ、スポット・雨天案・要確認事項の抜け漏れを自動チェックします。

4. **海外旅行や多言語でのプラン作成 → 4 言語に自動対応**
   > 「京都 3 泊 4 日の紅葉旅行を日本語で組んで。」「Plan a 3-day Seoul food trip in English.」
   - 会話の言語（繁体字中国語・英語・日本語・韓国語）に合わせて日付・交通表示・フォント・共有ボタンまで自動でローカライズします。

## 🗺️ Travel Plan

`skills/travel-plan` の現在のバージョンは **v1.5.0** です。

旅行計画を固定されたステートマシンに分解して実行します：

```text
INGEST → RESEARCH → PLAN → VALIDATE → RENDER → COMPLETE
```

主な特徴：

- **多言語出力（`trip.locale`）**：繁体字中国語（`zh-TW`）、英語（`en`）、日本語（`ja`）、韓国語（`ko`）に対応。Mobile HTML・Markdown・ルート図・日付・所要時間・UIラベルを一括切替できます（`format-html.sh --locales` で一覧表示）。
- **目的地フリー**：任意の国・地域の旅行計画に対応し、台湾向けには公式オープンデータ参照（`references/taiwan-data-sources.md`）を内蔵。
- **対話モード**：旅行コンシェルジュのように自然な会話で要件をヒアリング。
- **Batch モード**：別 Agent・ワークフロー・CI から JSON リクエストを受け取り、追加質問なしで処理。
- **Canonical Schema**：`request.schema.json`、`itinerary.schema.json`、`result.schema.json` による明確な入出力契約。
- **単一データソース**：Markdown・Mobile HTML・正規化 JSON を同一の itinerary JSON から生成。
- **決定論的な正規化**：現在時刻を暗黙に埋め込まず、同一入力から常にバイト単位で同一の JSON を生成。
- **Strict 検証**：最終出力・Batch 出力を CI の品質ゲートとして利用可能。
- **スナップショット再生**：調査済みデータを固定すれば、オフラインでも同じ行程を再現可能。
- **雨天プラン＆バッファ**：待ち時間・駐車・配車・チェックインの余裕時間と雨天代替案を管理。
- **リスト／ルート図切替**：[archify](https://github.com/tt-a1i/archify) に着想を得た日別スイムレーン図を搭載し、各スポットをタップして詳細を表示。
- **カラーテーマ**：コントラスト比 4.5:1 以上を検証済みの 5 テーマ（コーラル、オーシャンブルー、フォレストグリーン、ウォームアンバー、フェスティバルパープル）。`format-html.sh --themes ja` で一覧表示できます。

## 🎨 Travel Editorial（クリエイティブ展示版 HTML）

`skills/travel-editorial`（**v1.0.0**）は `travel-plan` と連携する独立したデザイン表現スキルです。検証済みの Canonical Itinerary JSON を入力として、目的地や季節に合った雑誌風・旅ノート風・ポストカード風の単一 HTML を自由に制作します（`zh-TW` / `en` / `ja` / `ko` 対応）。`skills/travel-editorial/scripts/check-html.sh` で事実の欠落・言語一致・レスポンシブ・安全性を自動チェックします。

## インストール

### Skill Linker を使用

```bash
npx skill-linker --from https://github.com/raybird/travel-skill
```

ローカルからインストールする場合：

```bash
npx skill-linker ./travel-skills
```

## 🚀 対話での利用例

> 「家族 5 人で台北へ 3 日間旅行します。最終日は 17:30 までに戻りたいです。雨天プラン付きのスマホ用 HTML 行程表を作ってください。」

Agent は `SKILL.md` と実行契約に従って要件整理・最新情報の確認・Canonical JSON 作成（`trip.locale: "ja"`）・検証・レンダリングを行います。

## ⚙️ Reproducible Pipeline

```bash
# ドラフト検証（警告のみ表示）
skills/travel-plan/scripts/format-json.sh itinerary.json normalized.json

# 本番 / CI 向け Strict 検証と出力
skills/travel-plan/scripts/format-json.sh --strict itinerary.json normalized.json
skills/travel-plan/scripts/format-html.sh normalized.json itinerary.html
skills/travel-plan/scripts/format-markdown.sh normalized.json itinerary.md
```

タイムスタンプを再現可能に固定したい場合：

```bash
skills/travel-plan/scripts/format-json.sh --strict \
  --generated-at 2026-09-16T06:30:00Z \
  itinerary.json normalized.json
```

## 🧪 検証

```bash
bash skills/travel-plan/validate.sh
bash skills/travel-editorial/validate.sh
```

スキル構成、JSON Schema、Strict 検証、バイト単位の再現性、ルート図の整合性、HTML エスケープ、カラーテーマのコントラスト比、および 4 言語（`zh-TW` / `en` / `ja` / `ko`）の翻訳キー完全性を一括検証します。

---

*Travel Skills Project — executable, testable, multilingual travel planning for AI Agents.*
