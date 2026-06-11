# Floating Island TODO

## Summary

현재 앱에는 mixed 환경의 `mixed_house`와 full 환경의 `full_sign`이 별도 모델 에셋으로 존재한다. 두 엔티티는 기능적으로 같은 공중섬 역할이므로, 공통 `IslandRootEntity` 아래에서 active model만 교체한다.

공중섬 위치, 모델 교체, 패널 위치, 드래그 핸들은 `FloatingIslandController`가 담당한다. `ImmersiveView`는 full 배경 씬을 추가/제거하고, `FloatingIslandAttachmentView`는 공통 공중섬 root와 control panel attachment를 관리한다.

## Current Structure

```text
ImmersiveView
├─ RealityView
│  └─ full
│     └─ full_sign 비활성화
└─ FloatingIslandAttachmentView
   └─ RealityView
      ├─ islandRootEntity
      │  ├─ IslandVisualRoot
      │  │  ├─ mixed_house
      │  │  └─ full_sign
      │  ├─ IslandPanelAnchor
      │  └─ islandDragHandle
      └─ controlPanel attachment
```

## Current Behavior

- `mixed_house`와 `full_sign`은 `FloatingIslandAttachmentView`에서 별도 모델 에셋으로 로드한 뒤 `IslandVisualRoot` 아래에 붙는다.
- `full` 씬 안에 포함된 기존 `full_sign`은 중복 표시를 막기 위해 비활성화한다.
- mixed 모드에서는 `mixed_house`가 보이고, full 모드에서는 `full_sign`이 보인다.
- full 모드에서는 `full` 씬을 `content.add(house)`로 추가하고, mixed로 돌아오면 `removeFromParent()` 한다.
- 패널은 mixed/full 모두 `islandRootEntity.position + panelOffset`을 기준으로 이동한다.
- 공중섬 드래그는 mixed/full 모두 같은 `islandDragHandle`로 처리한다.
- 패널 위치 계산은 `FloatingIslandPlacement`가 담당한다.
- mixed 공중섬의 `IslandRootEntity`, `IslandVisualRoot`, `IslandPanelAnchor`, `islandDragHandle` 생성은 `FloatingIslandController`가 담당한다.
- mixed/full 전환 시 active model 표시 여부와 control panel 위치 갱신은 `FloatingIslandController.updateMode`가 담당한다.

## Why This Is Not Ideal

- full 배경 씬 안에는 아직 원본 `full_sign`이 포함되어 있어서, 코드에서 비활성화해야 한다.
- `FloatingIslandAttachmentView`가 control panel attachment와 공통 공중섬 root를 함께 관리한다.
- 공중섬 모델 로드는 `mixed_house.usdc`, `full_sign.usdc`를 직접 로드하는 단일 경로로 고정되어 있다.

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
- 패널 위치 계산을 공통 `islandPosition` 기준으로 통합한다.
- full 환경 전체와 `full_sign` 공중섬 역할을 분리한다.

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
- 완료: `mixed_house.usdc`, `full_sign.usdc`를 별도 모델로 로드해 공통 `IslandVisualRoot` 아래에서 교체하는 경로 추가.
- 완료: unified 공중섬 경로에서는 full 씬에 포함된 기존 `full_sign`을 비활성화하고, full 전용 drag handle 생성을 중단함.
- 완료: 레거시 full 전용 drag handle과 `fullPanelPosition` 상태를 제거함.
- 완료: `configureMixedRoot`, `updateMixedRootPosition`, `mixedPanelPosition` 등 mixed 전용으로 보이던 공통 API 이름을 `configureRoot`, `updateRootPosition`, `panelPosition`으로 정리함.
- 완료: `SceneConfig.shouldUseUnifiedFloatingIslandModels` 플래그와 `mixed.usda` fallback 로드 경로를 제거함.
- 완료: `PanelAttachmentView`를 `FloatingIslandAttachmentView`로 이름 변경함.
- 완료: 공중섬 모델과 bobbing animation이 중복 attach/play 되지 않도록 방어를 추가함.
- 다음: unified 경로가 기기에서 안정적으로 보이는지 확인한다.
- 다음: 공통 `FloatingIslandRoot`가 가져야 할 엔티티 소유권과 상태 생명주기를 설계한다.

## Migration Notes

- full 씬 안의 원본 `full_sign`은 아직 에셋에 남아 있으므로, 런타임에서 비활성화한다.
- 기기에서 위치/스케일/회전이 안정적으로 보이는지 확인한다.
- `FloatingIslandAttachmentView`는 공중섬 root와 패널 attachment를 같은 `RealityView`에서 관리한다.
