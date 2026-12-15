# Travel Skills

[English](README.md) | [繁體中文](README.zh-TW.md) | [日本語](README.ja.md) | **한국어**

AI Agent를 위해 설계된 여행 플래닝 스킬 라이브러리입니다. 핵심 스킬인 `travel-plan`은 단순 프롬프트가 아니라 Agent, CLI, CI에서 공통으로 사용할 수 있는 검증 가능하고 다국어(`zh-TW` / `en` / `ja` / `ko`)를 지원하는 실행 계약을 제공합니다. 모든 여행지에 사용할 수 있으며 대만 공식 데이터 소스 참조도 내장되어 있습니다.

## 💡 이런 상황에 활용해 보세요 (스킬 선택 가이드)

복잡한 명령어 없이 평소 말투로 Agent에게 요청하면 됩니다:

1. **여행 중에 폰으로 바로 열어볼 실용 일정표가 필요할 때 → `travel-plan`**
   > "가족 5명이 3일 동안 타이베이 여행을 가요. 막내가 오후에 쉽게 피곤해하고, 마지막 날 17:30 전에는 복귀해야 해요. 우천 대안이 포함된 모바일 HTML 일정표를 만들어 주세요."
   - 오프라인에서도 열리는 **실용 모바일 HTML**(일별 탭, 맑음/우천 전환, 경로도, Google Maps 버튼)을 생성합니다.

2. **출발 전이나 여행 도중 일정을 수정하고 싶을 때 → `travel-plan`**
   > "둘째 날 오후에 비 예보가 있어서 야외 일정을 실내로 바꾸고 저녁 식사를 30분 앞당겨 줘."
   - 동일한 Canonical JSON만 수정해 변경 이력을 남기고, 나머지 일정을 깨뜨리지 않고 깔끔하게 다시 렌더링합니다.

3. **동행자에게 공유할 예쁜 매거진/트래블 노트 페이지를 만들고 싶을 때 → `travel-editorial`**
   > "이 일정을 가을 여행 매거진·트래블 노트 느낌의 웹페이지로 꾸며서 가족 단톡방에 공유하고 싶어!"
   - 검증된 같은 JSON을 바탕으로 표지와 레이아웃을 자유롭게 디자인하면서도, 모든 장소·우천 대안·확인 필요 항목이 빠지지 않도록 자동 검증합니다.

4. **해외여행이나 다국어 일정이 필요할 때 → 4개 언어 자동 지원**
   > "도쿄 3박 4일 카페·쇼핑 여행 일정을 한국어로 짜줘." / "Plan a 3-day Taipei food trip in English."
   - 대화 언어(번체 중국어·영어·일본어·한국어)에 맞춰 날짜 형식, 교통 라벨, 폰트, 공유 버튼까지 자동으로 현지화됩니다.

## 🗺️ Travel Plan

`skills/travel-plan`의 현재 버전은 **v1.5.0**입니다.

여행 계획을 고정된 상태 머신으로 처리합니다:

```text
INGEST → RESEARCH → PLAN → VALIDATE → RENDER → COMPLETE
```

핵심 설계:

- **다국어 출력 (`trip.locale`)**: 번체 중국어(`zh-TW`), 영어(`en`), 일본어(`ja`), 한국어(`ko`) 지원. Mobile HTML, Markdown, 경로도, 날짜, 소요 시간, UI 라벨을 일괄 전환합니다 (`format-html.sh --locales`로 목록 확인).
- **모든 여행지 지원**: 특정 국가에 제한되지 않으며, 대만 여행 시 내장된 공식 데이터 소스(`references/taiwan-data-sources.md`)를 우선 참고합니다.
- **대화형 모드**: 여행 컨설턴트처럼 자연스럽게 요구사항을 수집합니다.
- **Batch 모드**: 다른 Agent, 워크플로, CI에서 JSON 요청을 직접 받아 추가 질문 없이 실행합니다.
- **Canonical Schema**: `request.schema.json`, `itinerary.schema.json`, `result.schema.json`으로 입출력 계약을 고정합니다.
- **단일 데이터 소스**: Markdown, Mobile HTML, 정규화 JSON 모두 동일한 itinerary JSON에서 생성됩니다.
- **결정론적 정규화**: 현재 시각을 임의로 삽입하지 않으며, 동일한 입력에서 항상 바이트 단위로 동일한 JSON을 생성합니다.
- **Strict 검증**: 최종/Batch 출력을 CI 배포 게이트로 활용할 수 있습니다.
- **스냅샷 재생**: 조사한 외부 데이터를 고정하면 오프라인에서도 동일한 일정을 재현할 수 있습니다.
- **우천 대안 및 여유 시간**: 대기·주차·호출택시·체크인 버퍼와 비 올 때의 대안을 함께 관리합니다.
- **목록 / 경로도 전환**: [archify](https://github.com/tt-a1i/archify)에서 영감을 받은 일별 스윔레인 경로도를 제공하며, 각 장소를 눌러 상세 정보를 확인할 수 있습니다.
- **컬러 테마**: WCAG 대비 4.5:1 이상을 검증한 5가지 테마(코랄, 오션 블루, 포레스트 그린, 웜 앰버, 페스티벌 퍼플). `format-html.sh --themes ko`로 확인할 수 있습니다.

## 🎨 Travel Editorial (크리에이티브 전시용 HTML)

`skills/travel-editorial` (**v1.0.0**)은 `travel-plan`과 함께 사용하는 독립 표현 계층 스킬입니다. 검증된 Canonical Itinerary JSON을 입력으로 받아 여행지·계절·동행자에 맞춘 매거진/트래블 노트/엽서 스타일의 단일 HTML을 자유롭게 제작합니다 (`zh-TW` / `en` / `ja` / `ko` 지원). `skills/travel-editorial/scripts/check-html.sh`로 사실 보존, 언어 일치, 모바일 뷰포트, URL 안전성을 자동 검증합니다.

## 설치

### Skill Linker 사용

```bash
npx skill-linker --from https://github.com/raybird/travel-skill
```

로컬 저장소에서 설치:

```bash
npx skill-linker ./travel-skills
```

## 🚀 대화형 사용 예시

> "가족 5명이 3일 동안 타이베이 여행을 가려고 합니다. 마지막 날 17:30 전에는 복귀해야 해요. 우천 대안이 포함된 모바일 HTML 일정표를 만들어 주세요."

Agent는 `SKILL.md`와 실행 계약에 따라 요구사항 수집, 최신 정보 확인, Canonical JSON 생성(`trip.locale: "ko"`), 검증, 렌더링을 순서대로 수행합니다.

## ⚙️ Reproducible Pipeline

```bash
# 초안 검증 (경고만 표시)
skills/travel-plan/scripts/format-json.sh itinerary.json normalized.json

# 최종 / CI용 Strict 검증 및 렌더링
skills/travel-plan/scripts/format-json.sh --strict itinerary.json normalized.json
skills/travel-plan/scripts/format-html.sh normalized.json itinerary.html
skills/travel-plan/scripts/format-markdown.sh normalized.json itinerary.md
```

재현 가능한 타임스탬프 지정:

```bash
skills/travel-plan/scripts/format-json.sh --strict \
  --generated-at 2026-09-16T06:30:00Z \
  itinerary.json normalized.json
```

## 🧪 검증

```bash
bash skills/travel-plan/validate.sh
bash skills/travel-editorial/validate.sh
```

스킬 구조, JSON Schema, Strict 검증, 바이트 단위 재현성, 경로도 정합성, HTML 이스케이프, 컬러 테마 대비율, 그리고 4개 언어(`zh-TW` / `en` / `ja` / `ko`) 번역 키 완전성을 자동으로 검사합니다.

---

*Travel Skills Project — executable, testable, multilingual travel planning for AI Agents.*
