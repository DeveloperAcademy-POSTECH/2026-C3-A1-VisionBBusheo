# Floating Island TODO

## Summary

현재 앱에는 mixed 환경의 `mixed_house`와 full 환경의 `full_sign`이 별도 흐름으로 관리된다. 두 엔티티는 기능적으로 같은 공중섬 역할을 하지만, 지금은 로드 위치, 드래그 핸들, 패널 위치 계산, 표시 전환 방식이 분리되어 있다.

이번 커밋에서는 구조를 바꾸지 않고 현재 의도와 다음 리팩토링 TODO를 명확히 남긴다.

## Current Structure

```text
ImmersiveView
├─ RealityView
│  ├─ full
│  │  └─ full_sign
│  └─ signDragHandle
└─ PanelAttachmentView
   └─ RealityView
      ├─ islandRootEntity
      │  ├─ mixed
      │  │  └─ mixed_house
      │  └─ islandDragHandle
      └─ controlPanel attachment
```

## Current Behavior

- `mixed_house`는 `PanelAttachmentView`에서 `mixed` 씬을 로드한 뒤 `islandRootEntity` 아래에 붙는다.
- `full_sign`은 `ImmersiveView`에서 `full` 씬을 로드한 뒤 `findEntity(named: "full_sign")`으로 찾는다.
- mixed 모드에서는 `mixed` 씬이 보이고, full 모드에서는 `mixed` 씬을 `isEnabled = false`로 숨긴다.
- full 모드에서는 `full` 씬을 `content.add(house)`로 추가하고, mixed로 돌아오면 `removeFromParent()` 한다.
- 패널은 mixed에서는 `islandRootEntity.position + panelOffset`, full에서는 `appModel.fullPanelPosition`을 기준으로 이동한다.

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
- 패널 위치 계산을 `PanelAnchor` 기준으로 통합한다.
- `appModel.fullPanelPosition`과 `appModel.islandPosition`의 역할을 정리한다.
- full 환경 전체와 `full_sign` 공중섬 역할을 분리할 수 있는지 Reality Composer Pro 에셋 구조를 확인한다.
- 가능하다면 `mixed_house`, `full_sign`, `full_environment`를 별도 에셋으로 분리한다.

## Migration Notes

- 이번 단계에서는 기능 동작을 바꾸지 않는다.
- 막바지 PR 리스크를 줄이기 위해 mixed/full 공중섬 통합은 별도 이슈에서 처리한다.
- 먼저 공통 상태와 패널 기준점을 만들고, 그 다음 모델 교체 구조로 이동하는 순서가 안전하다.
