import Foundation

/// 터치/쓰다듬기 판정에 사용하는 파라미터 모음.
/// 기본값이 곧 프로덕션 값이며, 테스트에서는 개별 값을 바꿔서 주입한다.
///
/// 거리 기준에 대한 중요한 규칙:
/// 모든 거리 판정은 캐릭터 **표면으로부터의 거리**(surface distance)를 기준으로 한다.
/// 호출 측이 매 프레임 캐릭터 크기(visualBounds)에서 계산한 `contactRadius`를 넘겨주고,
/// evaluator는 `중심 거리 - contactRadius`로 표면 거리를 구한다.
/// 따라서 여기의 margin 값들은 캐릭터 크기와 무관하게 "표면에서 몇 cm"를 의미한다.
public struct InteractionTuning: Sendable {

    // MARK: - Touch (표면 접촉)

    /// 검지 끝이 표면에서 이 margin 안으로 들어오면 터치 후보.
    /// 0이면 표면에 정확히 닿아야 하고, 음수면 살짝 눌러야 한다
    public var touchStartSurfaceMargin: Float = 0.01

    /// 표면에서 이 이상 멀어지면 터치 종료 (시작 margin과의 차이가 히스테리시스)
    public var touchEndSurfaceMargin: Float = 0.035

    /// 접근하는 반경 방향 속도(m/s)가 이 이상이고 접선 속도보다 우세하면
    /// 대기 없이 즉시 터치. 빠르게 때리듯 만지는 손을 쓰다듬기로 오인하지 않기 위한 핵심 규칙
    public var fastPokeRadialSpeed: Float = 0.25

    /// 느리게 접촉한 손은 이 시간 뒤 터치 확정.
    /// 쓰다듬기가 시작되는지 관찰하는 최소 시간
    public var touchConfirmDelay: TimeInterval = 0.12

    /// 스트로크성(접선 우세) 움직임이 진행 중이면 터치 확정을 미루는 최대 시간.
    /// 이 시간이 지나도 쓰다듬기가 확정되지 않으면 터치로 처리한다.
    /// 아주 느린 스트로크(0.09m/s)도 단방향 인정 기준(9cm)을 1초 안에 채우므로
    /// 그보다 여유 있게 잡는다
    public var touchHoldWhileStrokingMax: TimeInterval = 1.2

    // MARK: - 속도 추정

    /// 반경/접선 속도 추정에 사용하는 샘플 시간 창
    public var velocityWindow: TimeInterval = 0.08

    /// 속도 추정에 필요한 최소 샘플 간격. 이보다 짧으면 속도를 0으로 본다
    public var velocityMinimumSampleGap: TimeInterval = 0.016

    // MARK: - Petting (쓰다듬기)

    /// 표면에서 이 margin 안이면 쓰다듬기 추적 시작
    public var pettingStartSurfaceMargin: Float = 0.05

    /// 표면에서 이 이상 멀어지면 쓰다듬기 추적 종료
    public var pettingEndSurfaceMargin: Float = 0.07

    /// 한 프레임에서 이 정도 이상 움직였을 때만 움직임으로 인정
    public var pettingMinimumFrameMovementDelta: Float = 0.00025

    /// 쓰다듬기로 인정하기 위한 최소 접선 누적 이동량 (방향 반전이 있을 때)
    public var pettingMinimumTangentialMovement: Float = 0.05

    /// 방향 반전 없이 단방향 스트로크로 인정하는 접선 누적 이동량
    public var pettingSingleStrokeMinimumMovement: Float = 0.09

    /// 첫 의미 있는 움직임부터 이 시간 이상 지나야 쓰다듬기 확정.
    /// 빠르게 스치는 접촉(때리듯 만지기)이 쓰다듬기로 오인되는 것을 막는다
    public var pettingMinimumDuration: TimeInterval = 0.25

    /// 접선 누적이 반경 누적의 이 배수 이상이어야 쓰다듬기.
    /// 찔렀다 빼는(반경 왕복) 움직임이 쓰다듬기로 오인되는 것을 막는다
    public var pettingTangentialDominanceRatio: Float = 1.2

    /// 방향 반전으로 인정하는 방향 내적 기준 (이 값보다 작으면 반전)
    public var pettingReversalDotThreshold: Float = -0.3

    /// 방향 반전 1회로 인정하려면 직전 구간의 접선 이동이 이 이상이어야 함.
    /// 손 떨림 수준의 미세 왕복이 반전으로 세어지는 것을 막는다
    public var pettingMinimumStrokeSegment: Float = 0.02

    /// 쓰다듬기 움직임이 이 시간 이상 없으면 쓰다듬기 종료로 판단
    public var pettingEndGraceDuration: TimeInterval = 0.6

    /// 쓰다듬기 이벤트 쿨다운
    public var pettingEventCooldown: TimeInterval = 0.5

    /// 쓰다듬기 감지 후 터치 억제 시간.
    /// pettingEventCooldown보다 반드시 길어야 연속 쓰다듬기 중 터치 창이 열리지 않는다
    public var pettingTouchSuppressionDuration: TimeInterval = 0.9

    /// 쓰다듬기성 움직임이 최근에 있었다고 보는 시간 (터치 보류 판단에 사용)
    public var pettingRecentMovementDuration: TimeInterval = 0.12

    /// 터치 보류(스트로크 진행 중 판단)에 필요한 최근 접선 이동량.
    /// 최근 창(strokingHoldRecentWindow) 동안 이 이상 접선으로 움직여야
    /// "스트로크 중"으로 본다. 손 떨림(수 mm)은 걸리지 않는 크기
    public var strokingHoldRecentTangential: Float = 0.008

    /// 스트로크 진행 중 판단에 사용하는 최근 시간 창
    public var strokingHoldRecentWindow: TimeInterval = 0.25

    /// intensity 계산 기준. 누적 이동량이 이 값 이상이면 intensity 1.0
    public var pettingIntensityReferenceMovement: Float = 0.10

    public init() {}
}
