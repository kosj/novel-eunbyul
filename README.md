# 심야 호텔 아무르의 원더랜드 · Hotel Amour's Midnight Wonderland

고딕 여성향 비주얼 노벨. 자정부터 새벽 6시까지 호텔을 청소하고, 6시 종이 울리기 전에 로비로 돌아와야 한다.

- 엔진: **Godot 4.7.2** (GL Compatibility) · 대사 엔진: **Dialogic 2.0-alpha-20** (`addons/dialogic`, 고정 버전)
- 언어: 한국어(원문) · English · 日本語
- 플랫폼: PC(Windows/Linux) · Web

## 폴더

| 경로 | 내용 |
|---|---|
| `autoload/game_state.gd` | 밤 시계·호감도·잠식도·현실 유지도 (`GameState`) |
| `dialogic/characters/*.dch` | 캐릭터 · 표정 (생성: `python3 tools/gen_characters.py`) |
| `dialogic/timelines/*.dtl` | 시나리오 (한국어 원문, 줄마다 `#id:`) |
| `localization/dialogue.csv` | 번역 (`keys,ko,en,ja`) |
| `scenes/portraits/` | 표정 크로스페이드·깜빡임·입모양·리액션 초상화 |
| `scenes/ui/textbox/` | 하단 시네마틱 대사 밴드 (금색 헤어라인·이름 블록·시계바늘 대기 표시) |
| `scenes/ui/choices/` | 트럼프 카드 선택지 (부채꼴 등장·호버 리프트·클로즈업 줌) |
| `scenes/ui/hud/night_clock.gd` | 밤 시계 HUD (00:00→06:00, 05:30 이후 심장박동) |
| `autoload/screen_fx.gd` | 후처리(원더랜드 색조·잠식도 비네팅/색수차/그레인/글리치)·자정 시계바늘 와이프·플래시·흔들림 |
| `autoload/locale.gd` | 언어 전환 + 언어별 폰트 체인 (나눔명조 / 시포리 명조 / Cormorant Garamond, 모두 OFL) |
| `dialogic/styles/amour_style.tres` | Dialogic 스타일 (배경·초상화·입력·대사·선택지·백로그 레이어) |
| `assets/characters/` | 반신 스프라이트 (`_candidates/` = 시안 후보, 빌드 제외) |
| `tools/asset_pipeline/matte.py` | 생성 이미지 배경 제거 |
| `docs/PLAN.md` | 제작 계획 |

## 시나리오 작성 규칙 (Dialogic 2 문법)

```
join char_manager (lazy) center [animation="fade in up" length="0.6"]
char_manager (lazy): 어이쿠, 오늘도 시간 약속 하나는 칼같네, 우리 성실한 알바생. #id:pro001
- 사장님도 안 주무시고 기다리셨어요? #id:pro004
	set {reality_anchor} += 1
	char_manager (sigh): 내 둥지에 새로 들어온 식구가 첫 출근인데, 당연히 지켜봐야지. #id:pro005
do GameState.advance_time(15)
```

- 위치는 `at center`가 아니라 `center` (Dialogic 2 문법).
- 변수는 `{reality_anchor}`(Dialogic 변수)와 `{GameState.reality_anchor}` 둘 다 쓸 수 있고, 항상 동기화된다.
- 시간 경과는 `do GameState.advance_time(분)`, 자정 전환은 `do GameState.enter_wonderland()`.
- 연출 호출: `do ScreenFX.bell(3)`(자정 종), `do ScreenFX.midnight_begin()` → 배경 교체 → `do ScreenFX.midnight_reveal()`(시계바늘 와이프), `do ScreenFX.glitch(0.6)`, `do ScreenFX.shake(14, 0.4)`. 모두 끝날 때까지 타임라인이 기다린다.
- 표정 리액션은 캐릭터 파일에 정의되어 있다(`hop`/`shake`/`drop`/`lean`/`flash`). `flash`(얀데레·광기)는 화면 글리치와 붉은 플래시를 함께 낸다.
- 번역할 줄 끝에는 `#id:<고유키>`를 붙이고 `localization/dialogue.csv`에 `Text/<키>/text`(선택지는 `Choice/<키>/text`) 행을 추가한다.

## 실행 / 테스트

```bash
godot --path .                                   # 플레이
godot --headless --path . --import               # 임포트
godot --headless --path . -- --autoplay --locale=ja --choice=1   # 자동 플레이 스모크 테스트
godot --path . --write-movie out.png --fixed-fps 20 -- --demo --label=midnight   # 연출 프리뷰 영상
```

`main` 브랜치에 푸시하면 GitHub Actions가 3개 언어 × 선택지 분기 스모크 테스트를 돌리고 웹 빌드를 GitHub Pages에 올린다 (저장소 Settings → Pages → Source: GitHub Actions).

## 라이선스

Dialogic: MIT (`addons/dialogic/LICENSE.md`).
