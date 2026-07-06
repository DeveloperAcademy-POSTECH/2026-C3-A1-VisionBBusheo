# Pet / Touch 인터랙션 v2 — 표면 접촉 기반 재설계

> 작성일: 2026-07-05
> 관련 문서: [1차 원인 분석](./pet-touch-interaction-analysis.md), [1차 작업 리포트](./pet-touch-work-report.md)

---

## 1. 배경 — 1차 개선(p1-3 / p1-4 / p1-6)에서 남은 문제

실기기 체험 결과 세 브랜치 모두에서 동일한 문제가 확인되었다.

| 증상 | 원인 (1차 설계의 한계) |
|---|---|
| 터치가 되려면 천천히, 깊숙이(거의 중심까지) 찔러야 함 | ① 판정 기준이 **캐릭터 중심 거리**(5cm)라서 실제 표면보다 훨씬 안쪽에서만 터치 성립 ② 즉시 터치 폐지 + `touchCandidateDelay`(0.18s) + "최근 움직임 중 터치 보류"가 겹쳐, 접근 동작 자체의 접선 성분이 터치를 계속 미룸 |
| pet이 너무 예민하게 발동 | 접선 누적 2cm + 방향 반전 1회(또는 단방향 4cm)만으로 확정. 지속 시간 조건이 없어 순간적인 움직임도 통과 |
| 빠르게 (때리듯) 만지면 pet으로 오인 | 빠른 접근-후퇴의 잔여 접선 성분이 누적 기준을 쉽게 넘고, 터치는 "손이 멈춘 뒤 0.2~0.3초"를 기다리는 사이 pet이 선점 |

핵심 교훈: **"pet이 touch보다 먼저 판단하고, touch는 기다린다"는 우선순위가 사용자의 직관과 반대**였다. 사람은 빠르게 콕 찌르는 걸 터치로, 표면을 따라 문지르는 걸 쓰다듬기로 기대한다.

---

## 2. 브랜치 구성

1차 브랜치 스택과 달리, 이번에는 develop에서 새로 시작한다.

```mermaid
flowchart LR
    D["develop"] --> A["fix/pet-touch-scale-restore<br/>짜부(스케일 오염) 수정만"]
    A --> B["feature/pet-touch-separation-v2<br/>표면 접촉 기반 재설계"]
    D -.-> P["feature/pet-touch-separation-p1-3/4/6<br/>(1차 개선, 보존)"]
```

| 브랜치 | 내용 |
|---|---|
| `fix/pet-touch-scale-restore` | develop 직후 상태에서 **짜부 버그(P3)만** 수정한 안전한 베이스라인. pet/touch 판정 로직은 develop 그대로 |
| `feature/pet-touch-separation-v2` | 베이스라인 위에 판정 로직 전면 재설계 + bobbing 근접 감쇠 |

베이스라인에 포함된 짜부 수정:

- `animatePetShakeLoop`의 레벨업 연출 `await` 재개 직후 취소 재확인 (복원 후 눌린 스케일 재기록 차단)
- shake 루프가 취소로 끝났으면 release/복원을 재실행하지 않음
- 스케일 복원 기준을 `connect()` 시점의 rest scale로 단일화(`restoreRestScales()`) — pet 복원과 Yaru 액션 복원 모두 적용

---

## 3. v2 판정 설계

### 3.1 원칙

1. **터치는 "표면 접촉"이다.** 캐릭터 중심 거리 대신, 매 프레임 `visualBounds`로 계산한 **표면 반경(타원체 근사) + 여유(margin)** 기준으로 판정한다. 캐릭터 크기가 바뀌어도 파라미터를 다시 맞출 필요가 없다.
2. **빠른 접근은 즉시 터치다.** 접근 반경 속도가 크고(≥0.25m/s) 접선보다 우세하면 표면에 닿는 프레임에 바로 터치. "때리듯 만지기"가 pet으로 오인될 여지를 원천 차단한다.
3. **쓰다듬기는 "표면 위에서 지속되는 접선 이동"이다.** 접선 누적 상향 + **최소 지속시간(0.25s)** + **접선/반경 우세비(1.2배)** + 방향 반전(구간 2cm 이상) 또는 긴 단방향(9cm)을 모두 요구한다.
4. **스트로크가 진행 중일 때만 터치를 보류한다.** "최근 0.25초의 접선 이동량"이 손 떨림보다 확실히 클 때만 보류하므로, 가만히 올려둔 손이나 곧게 찌르는 손은 지연 없이(0.12s) 터치가 된다.

### 3.2 프레임 판정 흐름

```mermaid
flowchart TD
    A["프레임 입력<br/>검지 끝 + 추적 포인트 + 표면 반경"] --> B{"쓰다듬기 존?<br/>표면 5cm 이내"}
    B -- 진입 --> C["이동을 접선/반경으로 분해해 누적"]
    C --> D{"쓰다듬기 확정?<br/>접선≥5cm + 0.25s 이상<br/>+ 접선 우세 + 반전 or 단방향 9cm"}
    D -- 확정 --> E["pettingDetected<br/>진행 중 터치는 종료"]
    D -- 미확정 --> F{"pet 진행/직후<br/>또는 컨트롤러 억제?"}
    F -- 예 --> G["터치 차단 + 재진입 요구"]
    F -- 아니오 --> H{"검지 끝이 표면 1cm 이내?"}
    H -- 아니오 --> Z["대기"]
    H -- 예 --> I{"접근 속도 ≥ 0.25m/s<br/>이고 반경 우세?"}
    I -- 예 --> J["즉시 touchBegan"]
    I -- 아니오 --> K{"스트로크 진행 중?<br/>최근 0.25s 접선 ≥ 8mm"}
    K -- 예 --> L["터치 보류 (pet에게 기회)"]
    K -- 아니오 --> M["0.12s 확인 후 touchBegan"]
```

### 3.3 1차(p1-6) 대비 달라진 점

| 항목 | p1-6 | v2 |
|---|---|---|
| 거리 기준 | 캐릭터 중심 거리 (고정값) | **표면 거리** (visualBounds 타원체 반경 + margin) |
| 빠른 접촉 | 즉시 터치 폐지 → 항상 0.18s+ 대기 | **반경 속도 ≥ 0.25m/s면 즉시 터치** |
| 느린 접촉 | 0.18s 대기 + 최근 움직임 있으면 무기한 보류 | 0.12s 확인, **스트로크 중일 때만** 보류 |
| pet 확정 | 접선 2cm + 반전 1회 (단방향 4cm) | 접선 5cm + **0.25s 이상** + **접선/반경 1.2배 우세** + 반전(구간 2cm↑) or 단방향 9cm |
| 방향 반전 | 프레임 단위 부호 반전 (떨림도 카운트) | **구간 길이 2cm 이상**인 반전만 카운트 |
| 축 처리 | 수평/수직 축 선택 + 기준 방향 고정 | 3차원 접선 벡터 직접 추적 (축 개념 제거) |
| 다중 추적 포인트 (P6) | 있음 | 유지 (검지/중지/손바닥, 쓰다듬기 범위·이동은 다중, 찌르기는 검지 단일) |
| pet↔touch 배타 (P1) | 있음 | 유지 (pet 진행/유예 중 터치 차단, 재진입 규칙, 컨트롤러 2차 방어) |

### 3.4 시나리오별 기대 동작

| 사용자 행동 | 판정 |
|---|---|
| 빠르게 콕 찌르기 / 때리듯 만지기 | 표면에 닿는 즉시 **touch** (pet 오인 없음) |
| 천천히 손가락을 표면에 대기 | 0.12초 뒤 **touch** (중심까지 밀어넣을 필요 없음) |
| 표면을 따라 문지르기 (왕복) | 0.3초 안팎에 **pet**, 터치 발동 없음 |
| 한 방향으로 길게 쓸기 | 9cm 누적 시 **pet** |
| 찔렀다 뺐다 반복 | 반경 우세 → pet 안 됨, 매번 **touch** |
| 표면을 빠르게 스치고 지나가기 | 체류 시간 부족 → 아무것도 발동 안 함 |
| 살짝 문지르기 (2cm 미만 왕복) | 누적 부족 → pet 안 됨 |

---

## 4. Bobbing 근접 감쇠

**요구**: 손이 캐릭터 15cm 안으로 들어오면 위아래 둥실거림을 ±1cm로 줄이되, 애니메이션이 뚝 끊기면 안 된다.

**구현**: RealityKit `FromToByAnimation`(진폭 변경 시 재시작이 필요해 끊김)을 버리고, 매 프레임 사인 곡선으로 y를 직접 구동하는 `BobbingMotion`(InteractionCore)으로 교체했다.

- `y = amplitude × sin(phase)` — **위상(phase)은 항상 연속**으로 진행
- 진폭은 목표값으로 **지수 평활 수렴**(시상수 0.35s) — 목표가 4cm↔1cm로 바뀌어도 부드럽게 전환
- 손 근접 판정은 히스테리시스(진입 15cm / 이탈 18cm, **표면 기준 거리**)로 경계 떨림 방지
- 재시작(`startBobbing`) 시 현재 y 오프셋에 위상을 맞춰(`asin`) 이어지므로 점프 없음
- 기존 `startBobbing / pauseBobbing / stopBobbingForInterrupt / resetBobbing` 호출부는 그대로 동작

| 파라미터 (`AnimationConfig`) | 값 |
|---|---|
| `bobbingAmplitude` | 0.04 (기존과 동일) |
| `bobbingCalmAmplitude` | 0.01 (위로 1cm, 아래로 1cm) |
| `bobbingCalmEnterDistance` / `bobbingCalmExitDistance` | 0.15 / 0.18 |
| `bobbingAmplitudeSmoothingTau` | 0.35s |

---

## 5. 파라미터 요약 (`InteractionCore/InteractionTuning.swift`)

모든 거리 판정은 **표면 기준**이다 (중심 거리 − 표면 반경).

| 파라미터 | 값 | 의미 |
|---|---|---|
| `touchStartSurfaceMargin` | 0.01 | 표면 1cm 안이면 터치 후보 |
| `touchEndSurfaceMargin` | 0.035 | 표면 3.5cm 밖이면 터치 종료 |
| `fastPokeRadialSpeed` | 0.25 m/s | 이 속도 이상 접근(반경 우세)이면 즉시 터치 |
| `touchConfirmDelay` | 0.12 s | 느린 접촉의 터치 확인 시간 |
| `touchHoldWhileStrokingMax` | 1.2 s | 스트로크 중 터치 보류 한도 |
| `pettingStartSurfaceMargin` / `End` | 0.05 / 0.07 | 쓰다듬기 추적 범위 |
| `pettingMinimumTangentialMovement` | 0.05 | pet 확정 최소 접선 누적 |
| `pettingSingleStrokeMinimumMovement` | 0.09 | 단방향 스트로크 인정 기준 |
| `pettingMinimumDuration` | 0.25 s | pet 확정 최소 지속시간 |
| `pettingTangentialDominanceRatio` | 1.2 | 접선 ≥ 반경 × 1.2 요구 |
| `pettingMinimumStrokeSegment` | 0.02 | 반전 1회로 인정할 최소 구간 |
| `strokingHoldRecentTangential` / `Window` | 0.008 / 0.25 s | 터치 보류 발동 기준 |

체감 조정이 필요하면 이 파일 한 곳만 보면 된다.

---

## 6. 검증

### 6.1 유닛 테스트 (macOS `swift test`, 결정적 시계 주입) — 26/26 통과

- **터치**: 빠른 접근 즉시 터치 / 빠른 넣었다빼기 3연속 = 터치 3회·pet 0회 / 느린 접촉 0.12s 확인 / 표면 margin 접촉만으로 터치 / 반경 왕복은 pet 오인 없음
- **쓰다듬기**: 표면 왕복 스트로크 = pet만 발동(터치 0) / 느린 긴 단방향 스트로크 pet 인정 / 미세 왕복·짧은 체류·빠른 스침은 모두 미발동 / 손바닥 포인트만으로 pet 인식
- **배타**: pet 진행 중 터치 차단 / 종료 후 재진입 요구 / 컨트롤러 억제 시 빠른 접근도 차단 / 비활성화 시 터치 종료
- **PettingGestureState 단위**: 지속시간·우세비·구간 반전·쿨다운·종료 유예 각각 검증
- **BobbingMotion**: 진폭 수렴·프레임 간 연속성(최대 변화량 4mm 미만)·resume 위상 일치·범위 밖 안전성

### 6.2 빌드

- `fix/pet-touch-scale-restore`: visionOS 시뮬레이터 SDK 빌드 성공
- `feature/pet-touch-separation-v2`: visionOS 시뮬레이터 SDK 빌드 성공

### 6.3 검증 한계 (실기기 확인 필요)

- 표면 반경(타원체 근사)이 실제 캐릭터 형상과 얼마나 맞는지 — 시작 시 출력되는 `캐릭터 bounds extents` 로그로 확인 가능
- `fastPokeRadialSpeed`(0.25m/s) 체감 — 사람마다 "빠른 터치" 속도가 다름
- bobbing 감쇠의 체감 (전환 속도, ±1cm 크기)
- 짜부 수정은 여전히 유닛 테스트 범위 밖 (RealityKit 의존) — 쓰다듬는 도중 반대 손 찌르기 시나리오 확인

---

## 7. 다음 단계

1. 실기기에서 `feature/pet-touch-separation-v2` 체험: 위 3.4 시나리오 표대로 동작하는지 확인
2. 필요 시 `InteractionTuning` / `AnimationConfig` 미세 조정
3. 채택 결정 후 PR: 베이스라인(`fix/pet-touch-scale-restore`)만 먼저 병합하는 것도 가능한 구조
