# Floating Island TODO

## Summary

현재 앱에는 mixed 환경의 `mixed_house`와 full 환경의 `full_sign`이 별도 흐름으로 관리된다. 두 엔티티는 기능적으로 같은 공중섬 역할을 하지만, 지금은 로드 위치, 드래그 핸들, 패널 위치 계산, 표시 전환 방식이 분리되어 있다.

이번 단계에서는 구조를 크게 바꾸지 않고 현재 의도와 다음 리팩토링 TODO를 명확히 남긴다. 또한 공중섬 관련 하드코딩 값을 `SceneConfig`로 모으고, 패널/핸들 위치 계산을 `FloatingIslandPlacement`로 분리한다.

## Current Structure

```text
ImmersiveView
├─ RealityView
│  ├─ full
│  │  └─ full_sign
│  └─ signDragHandle / fullDragHandle
└─ PanelAttachmentView
   └─ RealityView
      ├─ islandRootEntity
      │  ├─ IslandVisualRoot
      │  │  └─ mixed
      │  │     └─ mixed_house
      │  ├─ IslandPanelAnchor
      │  └─ islandDragHandle
      └─ controlPanel attachment
```

## Current Behavior

- `mixed_house`는 `PanelAttachmentView`에서 `mixed` 씬을 로드한 뒤 `islandRootEntity` 아래에 붙는다.
- `full_sign`은 `ImmersiveView`에서 `full` 씬을 로드한 뒤 `findEntity(named: "full_sign")`으로 찾고, `FloatingIslandController`에 참조로 넘긴다.
- mixed 모드에서는 `mixed` 씬이 보이고, full 모드에서는 `mixed` 씬을 `isEnabled = false`로 숨긴다.
- full 모드에서는 `full` 씬을 `content.add(house)`로 추가하고, mixed로 돌아오면 `removeFromParent()` 한다.
- 패널은 mixed에서는 `islandRootEntity.position + panelOffset`, full에서는 `appModel.fullPanelPosition`을 기준으로 이동한다.
- `mixed` 씬의 표시/숨김은 `PanelAttachmentView`가 담당한다. `ImmersiveView`의 `RealityView`에서는 `PanelAttachmentView`가 가진 mixed 엔티티를 직접 찾을 수 없다.
- 패널과 핸들 위치 계산은 `FloatingIslandPlacement`가 담당한다. 아직 상태와 드래그 로직은 mixed/full로 분리되어 있다.
- mixed 공중섬의 `IslandRootEntity`, `IslandVisualRoot`, `IslandPanelAnchor`, `islandDragHandle` 생성은 `FloatingIslandController`가 담당한다.
- full의 `full_sign`은 아직 `full` 에셋 안에 그대로 두지만, full drag handle 생성, full drag 갱신, full panel 위치 계산은 `FloatingIslandController`가 담당한다.
- mixed/full 전환 시 mixed 공중섬 표시 여부와 control panel 위치 갱신은 `FloatingIslandController.updateMode`가 담당한다.
- `SceneConfig.shouldAdoptFullSignIntoIslandVisualRoot`는 기본값 `false`다. 이 플래그를 켜면 `full_sign`을 `IslandVisualRoot` 아래로 옮기는 실험 API가 동작한다.
- 현재 `IslandRootEntity`는 `PanelAttachmentView`의 `RealityView`에 붙고, `full_sign`은 `ImmersiveView`의 `RealityView`에 있다. 그래서 controller는 root가 `ImmersiveView`의 `RealityView`에 붙었다고 표시된 경우에만 adoption을 허용한다.

## Why This Is Not Ideal

- `mixed_house`와 `full_sign`은 같은 역할인데 코드에서는 서로 다른 시스템처럼 관리된다.
- 드래그 로직이 `islandDragHandle`과 `signDragHandle`로 나뉘어 있다.
- 패널 위치가 mixed/full에서 다른 상태값으로 계산된다.
- 공중섬 위치, 패널 위치, 전환 로직을 수정할 때 여러 파일을 같이 봐야 한다.
- full/mixed 전환이 "모델만 교체"가 아니라 "서로 다른 흐름을 숨기고 추가하는 방식"이다.

## Target Structure

```text
RealityViewContent
├─ FloatingIslandRoot
│  ├─ IslandVisualRoot
│  │  └─ active island model
│  │     ├─ mixed_house
│  │     └─ full_sign
│  ├─ IslandDragHandle
│  └─ PanelAnchor
└─ controlPanel attachment
```

## Refactor Tasks

- `FloatingIslandController` 또는 `IslandSceneCoordinator`를 만들어 공중섬의 위치, 드래그, 패널 기준점을 한 곳에서 관리한다.
- mixed/full 공통 `IslandRootEntity`를 만든다.
- `mixed_house`와 `full_sign`을 공통 `IslandVisualRoot` 아래에서 교체하거나 숨김 처리한다.
- 패널 위치 계산을 `PanelAnchor` 기준으로 통합한다. 현재는 `FloatingIslandPlacement`로 위치 계산만 먼저 분리되어 있다.
- `appModel.fullPanelPosition`과 `appModel.islandPosition`의 역할을 정리한다. 현재는 직접 대입을 줄이고 `updateMixedIslandPosition`, `updateFullPanelPosition`, `clearFullPanelPosition`으로 상태 갱신을 모았다.
- full 환경 전체와 `full_sign` 공중섬 역할을 분리할 수 있는지 Reality Composer Pro 에셋 구조를 확인한다.
- 가능하다면 `mixed_house`, `full_sign`, `full_environment`를 별도 에셋으로 분리한다.

## Progress

- 완료: 현재 mixed/full 공중섬 구조와 목표 구조 문서화.
- 완료: 공중섬 관련 하드코딩 값을 `SceneConfig`로 이동.
- 완료: `IslandRootEntity` 이름 복구.
- 완료: `ImmersiveView`에서 다른 `RealityView`의 mixed 씬을 찾으려던 no-op 코드 제거.
- 완료: mixed/full 패널 및 핸들 위치 계산을 `FloatingIslandPlacement`로 분리.
- 완료: `AppModel`에 공중섬 위치/패널 위치 갱신 메서드를 추가해 direct assignment를 줄임.
- 완료: `FloatingIslandController`를 추가해 mixed 공중섬 root/visual/panelAnchor/dragHandle 소유권을 분리함.
- 완료: `full_sign`은 `full` 에셋 안에 유지하면서, full drag handle과 panel 위치 갱신을 `FloatingIslandController`로 이동.
- 완료: `full_sign`을 `IslandVisualRoot` 아래로 이동하는 실험 API와 안전 플래그를 추가함. 기본값은 꺼져 있다.
- 완료: root가 다른 `RealityView`에 붙은 상태에서 `full_sign` adoption이 실행되지 않도록 안전장치를 추가함.
- 완료: mixed 공중섬 표시 전환과 control panel 위치 갱신을 `FloatingIslandController` API로 이동.
- 다음: `mixed` 공중섬과 `full` 공중섬이 서로 다른 `RealityView`에 있는 문제를 해결할지 결정한다.
- 다음: 가능하면 공중섬 root와 패널 attachment를 같은 `RealityView`에서 관리하도록 구조를 재설계한다.
- 다음: 또는 Reality Composer Pro에서 `mixed_house`와 `full_sign`을 별도 에셋으로 분리해 공통 root 아래에 로드한다.
- 다음: `fullPanelPosition`과 `islandPosition`을 공통 FloatingIsland 상태로 합칠 수 있는지 설계한다.
- 다음: 공통 `FloatingIslandRoot`가 가져야 할 엔티티 소유권과 상태 생명주기를 설계한다.

## Migration Notes

- 이번 단계에서는 기능 동작을 바꾸지 않는다.
- 막바지 PR 리스크를 줄이기 위해 mixed/full 공중섬 통합은 별도 이슈에서 처리한다.
- 먼저 공통 상태와 패널 기준점을 만들고, 그 다음 모델 교체 구조로 이동하는 순서가 안전하다.
