# Pet / Touch 인터랙션 겹침 문제 분석 및 개선 제안

> 작성일: 2026-07-04
> 대상 코드: `OVO/OVO/Interaction/`, `OVO/OVO/Character/Animations/`

---

## 1. 요약 (TL;DR)

| 증상 | 근본 원인 |
|---|---|
| pet 도중 touch가 발동하여 애니메이션이 겹침 | ① touch와 pet이 **같은 검지 끝 ↔ 캐릭터 중심 거리 하나**로 판정되고, 두 범위가 1cm밖에 차이 나지 않음<br/>② 터치 억제 시간(0.45s)이 쓰다듬기 이벤트 쿨다운(0.5s)보다 **짧아서** 연속으로 쓰다듬는 중에도 주기적으로 터치 판정이 열림<br/>③ "쓰다듬는 중" 상태(`isPettingActive`)가 터치 판정을 막지 않음 |
| pet 제스처 인식이 잘 안 됨 | ④ **왕복(방향 전환 1회)이 필수 조건**이라 한 방향으로 길게 쓰다듬으면 영원히 인식 안 됨<br/>⑤ 쓰다듬기 조건(누적 2.5cm + 왕복)을 채우는 데 수백 ms가 걸리는데, 터치는 0.08s(4.5cm 이내면 0s)면 확정되어 **터치가 항상 선점** |
| pet → touch 전환 시 엔티티 짜부(스케일 미복원) | ⑥ 터치가 pet을 인터럽트하여 원상 복원한 **직후**, 취소된 pet 비동기 태스크가 `await` 지점에서 재개되면서 취소 확인 없이 **눌린(squash) 스케일을 다시 기록**함 → 복원 코드가 다시 실행되지 않아 짜부 고착 |

---

## 2. 현재 구조 개요

```mermaid
flowchart TD
    HT["HandTrackingSystem<br/>검지 끝 AnchorEntity"] --> TS["CharacterTouchSystem<br/>매 프레임 거리 판정"]
    TS -->|"touchBegan / touchEnded"| RC["RealitySceneCoordinator"]
    TS -->|"pettingDetected / Ended"| RC
    RC --> CC["CharacterController"]
    CC -->|touchedByHand| TA["TouchAnimation<br/>Yaru 액션 루프"]
    CC -->|pettedByHand| PA["PetAnimation<br/>squash → shake → release"]
```

- 손 위치는 **검지 끝(indexFingerTip) 앵커 1개**로만 추적한다 (`HandSide.swift:57-68`).
- 판정 기준점은 캐릭터 `visualBounds`의 **중심 단일 점**이다 (`CharacterTouchSystem.swift:243-261`).
- touch/pet 모두 이 "검지 끝 ↔ 중심점" 거리 스칼라 하나로 판정한다.

### 매 프레임 판정 순서 (`CharacterTouchSystem.updateHandTouch`)

```mermaid
flowchart TD
    S["매 프레임 거리 계산"] --> P2{"쓰다듬기 조건 충족?<br/>누적 2.5cm + 왕복 1회"}
    P2 -->|예| E1["pettingDetected 발행<br/>터치 후보 취소"]
    P2 -->|아니오| P3{"마지막 감지 후<br/>0.45s 이내?"}
    P3 -->|예| E2["터치 차단"]
    P3 -->|아니오| P4{"거리 4.5cm 미만?"}
    P4 -->|예| E3["대기 없이 즉시<br/>touchBegan"]
    P4 -->|아니오| P5["5cm 미만이면<br/>0.08s 후 touchBegan"]
```

---

## 3. 원인 상세 분석

### 3.1 [원인 ①] touch와 pet의 감지 영역이 사실상 동일

`SceneConfig.swift` 기준:

| 판정 | 시작 거리 | 종료 거리 |
|---|---|---|
| touch | 0.05 m (즉시 터치는 0.045 m) | 0.06 m |
| petting | 0.06 m | 0.10 m |

쓰다듬으려면 손을 캐릭터에 붙여야 하는데, petting 시작 범위(6cm)와 touch 시작 범위(5cm)의 차이가 1cm뿐이다. 즉 **쓰다듬기 범위에 들어온 손은 거의 항상 터치 범위에도 들어와 있다.** 거리 스칼라 하나만 보므로 "찌르기"와 "쓰다듬기"를 기하학적으로 구분할 방법이 없고, 시간 휴리스틱(아래 ②③)에만 의존하게 된다.

### 3.2 [원인 ②] 터치 억제 시간 < 쓰다듬기 이벤트 쿨다운 — 구조적 갭

- `pettingDetected` 이벤트는 최소 **0.5s 간격**으로만 발생한다 (`pettingEventCooldown = 0.5`, `PettingGestureState.swift:186-193`).
- 그런데 터치 억제(`shouldSuppressTouch`)는 **마지막 감지 시각 기준 0.45s**만 유지된다 (`pettingTouchSuppressionDuration = 0.45`).

즉 완벽하게 연속으로 쓰다듬고 있어도 매 사이클마다 최소 0.05초 이상 터치 판정이 열리는 창이 생긴다. 이때 검지 끝이 4.5cm 이내이면(쓰다듬는 중이면 흔한 상황) `immediateTouchStartThreshold`에 의해 **대기 시간 0초로 즉시 `touchBegan`이 발행**된다 (`CharacterTouchSystem.swift:187-197`). 이것이 "pet 할 때 검지가 collision 되어 touch가 나온다"고 느낀 현상의 정확한 메커니즘이다.

### 3.3 [원인 ③] "쓰다듬는 중" 상태가 터치를 막지 않음 + 미사용 방어 코드

- `pettingState.isPettingActive`(쓰다듬기가 진행 중임을 나타내는 플래그)는 터치 판정 단계에서 전혀 참조되지 않는다. 억제는 오직 "마지막 감지 후 경과 시간"만 본다.
- `PettingGestureState.hasRecentPettingMovement()`(최근 0.12s 내 쓰다듬기성 움직임이 있으면 true)는 **구현만 되어 있고 어디에서도 호출되지 않는다** (dead code). 원래 의도했던 "쓰다듬기성 움직임 중 터치 금지" 방어선이 연결되지 않은 상태다.
- `CharacterController.isTouchDisabled(for:)`는 손바닥 제스처(open palm) 중일 때만 true라서 pet 중에는 도움이 안 된다.

### 3.4 [원인 ④⑤] pet 제스처 인식이 어려운 이유

`PettingGestureState.update()`가 쓰다듬기로 인정하는 조건 (`PettingGestureState.swift:128-133`):

1. `directionChangeCount >= 1` — **반드시 왕복**(진행 방향이 한 번 이상 반전)해야 함
2. `accumulatedMovement >= 0.025` — 누적 이동 2.5cm 이상
3. 쿨다운(0.5s) 경과

문제점:

- **한 방향으로 쓸어내리는 스트로크는 조건 1을 영원히 만족하지 못한다.** "나는 잘 안 되는데 다른 사용자는 잘 된다"는 차이는 쓰다듬는 스타일(왕복 vs 단방향)의 차이일 가능성이 높다.
- 조건을 채우는 동안(일반적으로 0.3~0.7s) 손은 이미 터치 범위 안에 있고, 터치는 0.08s(4.5cm 이내면 0s)면 확정된다. **첫 접근에서 거의 항상 touch가 pet을 선점한다.**
- 검지 끝 1점만 추적하므로 손바닥 전체로 쓰다듬는 자연스러운 동작에서는 검지 끝이 6cm 범위를 들락날락하며 `reset`이 반복된다.
- 축 판정(`pettingAxisDominanceRatio = 1.0`)에서 수평/수직이 애매하게 섞인 대각선 움직임은 축이 자주 바뀌며, 축이 바뀔 때마다 누적값이 초기화된다 (`PettingGestureState.swift:104-116`).

### 3.5 [원인 ⑥] 짜부: 취소된 pet 태스크가 복원 이후 스케일을 다시 덮어씀

pet 애니메이션은 `body`/`eyes`/`yaruRoot`에 눌린 스케일(예: body `[1.2, 0.9, 1.05]`, eyes y=0.3)을 매 프레임 기록하는 비동기 태스크다 (`PetAnimation.swift:227-306`). 터치가 시작되면 `playTouchAnimation` → `interruptPetAnimation()`이 태스크를 취소하고 `restorePetPose()`로 원상 복원한다.

그런데 `animatePetShakeLoop`의 루프 본문에는 `await playPetLevelUpFeedback(...)`라는 중단점이 있고, **재개된 후 취소 여부를 다시 확인하지 않은 채 눌린 스케일을 transform에 기록한다**:

```mermaid
sequenceDiagram
    participant T as "터치 이벤트"
    participant C as CharacterController
    participant P as "petTask (비동기)"

    P->>P: shake 루프 - 눌린 스케일 매 프레임 기록
    P->>P: await 레벨업 연출 진입 (중단점)
    T->>C: touchBegan
    C->>P: petTask.cancel()
    C->>C: restorePetPose() 원상 복원
    P->>P: await 재개 - 취소 확인 없이<br/>눌린 스케일을 다시 기록
    P->>P: 다음 sleep에서 취소 감지 - return
    Note over C,P: 복원 코드는 재실행되지 않음 → 짜부 고착
```

- 루프의 취소 검사는 `while !Task.isCancelled`(루프 진입 시점)뿐이고, `await` 재개 지점과 transform 기록 사이에는 검사가 없다 (`PetAnimation.swift:238-305`).
- 취소된 태스크의 후반부는 `guard !Task.isCancelled else { return }`으로 조기 종료되므로, 복원(`restorePetPose`) / 상태 정리(`setPettingActive(false)`, `transition(to: .idle)`)가 다시 실행될 기회가 없다.
- 같은 패턴의 위험이 touch 쪽에도 있다: `playYaruAngry`, `playYaruHeadSpin` 등은 눈 스케일을 y=0.3으로 감기게 하고 캐릭터 스케일을 1.2배로 키우는데, pet이 이를 인터럽트하는 순간과 교차하면 **오염된 transform이 새 pet의 "원상 포즈"로 캡처**된다 (`startPettingAnimation`은 호출 시점의 현재 transform을 복원 기준으로 저장함, `PetAnimation.swift:60-66`). 이 경우 복원을 해도 찌그러진 상태가 기준이 되어 짜부가 유지된다.

부가 문제: 다른 손이 터치를 발동하면 `interruptPetAnimation(resetFlags: true)`가 **양손의 petting 플래그를 모두 리셋**하여, 반대 손이 계속 쓰다듬는 중이어도 상태가 뒤엉킨다.

---

## 4. 개선 제안

### 4.1 [P1] 인터랙션 배타 게이트 — "pet 중에는 touch 금지" (요구사항 직결)

사용자가 원하는 동작("pet 하는 도중에는 touch가 안 되면 좋겠다, touch는 pet 애니메이션이 끝난 후부터 감지")을 상태 기반으로 명시한다.

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Petting : 쓰다듬기 감지
    Idle --> Touched : 찌르기 감지
    Petting --> PetRelease : 손 이탈 또는 정지
    PetRelease --> Cooldown : 복귀 애니메이션 완료
    Cooldown --> Idle : 유예 0.3s 경과
    Touched --> Idle : 액션 사이클 완료
    note right of Petting : 터치 판정 차단
    note right of Cooldown : 터치 판정 차단
```

구현 포인트:

1. `CharacterController`에 계산 프로퍼티 추가:
   ```swift
   var isPettingInProgress: Bool {
       petTask != nil || isPetReleasePlaying
           || isLeftHandPettingActive || isRightHandPettingActive
   }
   ```
2. `RealitySceneCoordinator.setup`에서 `CharacterTouchSystem.start`에 **터치 전용 게이트 콜백**을 추가로 주입하고, `updateHandTouch`의 5단계(터치 판정) 직전에서만 확인한다.
   - 주의: 기존 `isTouchDisabled` 콜백에 petting 조건을 합치면 안 된다. 그 분기는 `pettingState.reset()`까지 수행하므로 (`CharacterTouchSystem.swift:75-87`) 쓰다듬기 추적 자체가 끊긴다. 별도 콜백(예: `isPokeSuppressed`)으로 분리해야 한다.
3. release 애니메이션 종료 후 짧은 유예(0.3s 내외)를 두고 터치 감지를 재개한다. 쓰다듬던 손을 떼는 마지막 동작이 터치로 오인되는 것을 막는다. 유예는 `CharacterController`가 release 완료 시각을 기록하고 게이트 콜백에서 참조하면 된다.
4. 추가로 "재진입 조건"을 두면 더 명확해진다: pet 종료 시점에 이미 터치 범위 안에 있던 손은, **한 번 범위 밖(`touchEndThreshold`)으로 나갔다가 다시 들어와야** 터치로 인정.

### 4.2 [P1] 억제 시간 갭 제거 + 미사용 방어 코드 연결

- `pettingTouchSuppressionDuration`: `0.45` → **0.8~1.0** (`pettingEventCooldown`(0.5)보다 반드시 크게). 연속 쓰다듬기 중 터치 창이 열리는 구조적 갭 제거.
- 터치 판정 직전에 `pettingState.hasRecentPettingMovement()`(이미 구현됨, 현재 미사용)를 확인하여, 쓰다듬기성 움직임이 최근에 있었으면 터치 후보를 만들지 않는다.
- `isPettingActive == true`인 동안에도 터치 후보 생성을 차단한다.

4.1을 적용하면 이 항목은 2차 방어선 역할이지만, 변경량이 매우 작으므로(상수 1개 + 조건 2개) 함께 적용을 권장한다.

### 4.3 [P2] 짜부 수정 — 취소 재검사 + 복원 기준 단일화

1. **`await` 재개 후 취소 재검사**: `animatePetShakeLoop`에서 `await playPetLevelUpFeedback(...)` 직후와 transform 기록 직전에 `guard !Task.isCancelled else { return }` 추가. 같은 원칙을 `animatePetRelease` 진입 전(현재 shake 루프와 release 사이에 검사 없음)에도 적용.
2. **복원 기준 포즈(rest pose)의 단일 소스화**: 현재는 애니메이션 시작 시마다 "그 순간의 transform"을 캡처해 복원 기준으로 삼는다(pet: `petPose`, touch: `YaruActionPose`). 인터럽트가 교차하면 오염된 포즈가 기준이 되어 짜부가 전파된다. `connect()` 시점에 `body`/`eyes`/`yaruRoot`의 기준 transform을 1회 저장해 두고, **scale 복원만큼은 항상 이 기준값으로** 되돌리는 것을 권장한다. (translation/rotation은 이동·회전 상태를 보존해야 하므로 기존 캡처 방식 유지 가능 — scale만 오염 시 시각적 파손이 크다.)
3. **정리 코드의 실행 보장**: `petTask` 본문에서 `setPettingActive(false)` / `restorePetPose()` / `petTask = nil`이 취소 경로에서도 반드시 실행되도록 태스크 종료부를 재구성한다 (취소 시 인터럽트 측이 복원했더라도 중복 실행이 안전하도록 멱등하게).
4. `interruptPetAnimation(resetFlags: true)`가 반대 손 플래그까지 리셋하는 문제: 인터럽트를 유발한 손만 리셋하거나, 반대 손이 petting 중이면 인터럽트 자체를 거부한다 (4.1 게이트 적용 시 이 상황 자체가 줄어든다).

### 4.4 [P3] pet 제스처 인식률 개선

1. **단방향 스트로크 인정**: `pettingDirectionChangeThreshold` `1` → `0`. 왕복 없이 누적 이동량만으로 첫 감지를 허용한다. 오인식(단순 통과 동작)을 막으려면 아래 2번의 접선 조건을 함께 건다.
2. **방향 성분 기반 poke/pet 판별** (가장 효과적인 구조 개선): 손 이동 벡터를 캐릭터 중심 기준 **반경 방향(radial) / 접선 방향(tangential)** 성분으로 분해한다.
   - 접선 성분 우세 + 누적 이동량 충족 → **pet**
   - 반경 방향으로 빠르게 진입 → **poke(touch)**
   - 이렇게 하면 "찌르기 = 캐릭터를 향해 들어오는 손", "쓰다듬기 = 표면을 따라 미끄러지는 손"이라는 사용자의 직관과 판정 기준이 일치하게 된다.
3. **감지 범위 분리**: `pettingStartThreshold` `0.06` → `0.09~0.10`. 쓰다듬기 추적이 터치 범위보다 충분히 바깥에서 먼저 시작되어, 손이 접근하는 동안 이동 이력을 쌓을 시간이 생긴다 (종료 범위는 이미 0.10이므로 시작/종료 히스테리시스는 유지하되 간격만 재조정).
4. **즉시 터치 폐지 또는 조건부화**: `immediateTouchStartThreshold`(0.045, 대기 0초)는 pet 중 오발동의 주범이다. 제거하거나, "petting 범위 밖에서 반경 방향으로 진입한 경우"에만 허용한다. `touchCandidateDelay` `0.08` → `0.15~0.20`으로 늘려 쓰다듬기 판별에 필요한 최소 관찰 시간을 확보한다 (0.15s는 찌르기 반응으로 체감상 여전히 즉각적이다).
5. **추적 포인트 보강** (선택): 검지 끝 외에 중지 끝·손바닥 중심 앵커를 추가하고, 그중 하나라도 범위 내이면 쓰다듬기 추적을 유지한다. 손바닥으로 쓰다듬는 자연스러운 동작의 인식률이 오른다.

### 4.5 파라미터 조정 요약표

| 파라미터 (`SceneConfig`) | 현재 | 제안 | 근거 |
|---|---|---|---|
| `pettingTouchSuppressionDuration` | 0.45 | 0.8~1.0 | 쿨다운(0.5)보다 길어야 갭이 없음 |
| `immediateTouchStartThreshold` | 0.045 | 폐지/조건부 | pet 중 즉시 터치의 주범 |
| `touchCandidateDelay` | 0.08 | 0.15~0.20 | 쓰다듬기 판별 관찰 시간 확보 |
| `pettingStartThreshold` | 0.06 | 0.09~0.10 | 터치 범위와 감지 시작점 분리 |
| `pettingDirectionChangeThreshold` | 1 | 0 | 단방향 스트로크 인정 |
| `pettingMinimumTotalMovement` | 0.025 | 0.02 | 첫 감지를 조금 더 빠르게 (선택) |

> 파라미터 조정만으로도 체감이 크게 개선되지만, ①(거리 스칼라 단일 판정)이라는 구조적 한계는 4.4-2(방향 성분 분해)까지 가야 해소된다.

---

## 5. 적용 우선순위

| 순위 | 항목 | 변경 규모 | 기대 효과 |
|---|---|---|---|
| 1 | 4.1 배타 게이트 (pet 중 touch 차단 + 종료 후 유예) | 소 | 겹침 현상 제거 (요구사항 직결) |
| 2 | 4.2 억제 시간 갭 제거 + dead code 연결 | 극소 | pet 중 터치 오발동 2차 방어 |
| 3 | 4.3 짜부 수정 (취소 재검사 + rest pose 단일화) | 중 | 스케일 고착 버그 근절 |
| 4 | 4.5 파라미터 조정 | 극소 | pet 인식률 즉시 개선 |
| 5 | 4.4-2 방향 성분 기반 판별 | 중 | poke/pet의 의미적 분리 (구조 개선) |
| 6 | 4.4-5 추적 포인트 보강 | 중 | 손바닥 쓰다듬기 지원 |

1~4는 서로 독립적이므로 개별 PR로 나눠 적용·검증할 수 있다. 5·6은 1~4 적용 후 체감을 보고 결정해도 된다.
