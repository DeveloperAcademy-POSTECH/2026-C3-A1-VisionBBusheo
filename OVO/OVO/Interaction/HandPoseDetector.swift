import ARKit
import simd

struct HandPoseDebugInfo {
    let hand: HandSide

    let palmPosition: SIMD3<Float>
    let characterPalmTargetPosition: SIMD3<Float>
    let palmNormal: SIMD3<Float>
    let palmNormalEndPosition: SIMD3<Float>

    let palmUpDot: Float
    let fingerSpreadScore: Float
    let fingerStraightnessScore: Float
    let thumbIndexSpreadScore: Float

    let isPalmFacingUpEnter: Bool
    let isPalmFacingUpExit: Bool

    let isFingerSpreadEnter: Bool
    let isFingerSpreadExit: Bool

    let isFingerStraightEnter: Bool
    let isFingerStraightExit: Bool

    let isThumbSeparatedEnter: Bool
    let isThumbSeparatedExit: Bool

    // 최종 포즈
    var isCandidateForEnter: Bool {
        isPalmFacingUpEnter &&
        isFingerSpreadEnter &&
        isFingerStraightEnter &&
        isThumbSeparatedEnter
    }

    var isCandidateForExit: Bool {
        isPalmFacingUpExit &&
        isFingerSpreadExit &&
        isFingerStraightExit &&
        isThumbSeparatedExit
    }
}

final class HandPoseDetector {

    func evaluate(
        hand anchor: HandAnchor,
        side: HandSide
    ) -> HandPoseDebugInfo? {
        guard anchor.isTracked else {
            return nil
        }

        guard
            // 손목 관절
            let wrist = jointWorldPosition(.wrist, in: anchor),
            // 검지 손가락이 손바닥에서 시작되는 쪽 위치
            let indexBase = jointWorldPosition(.indexFingerMetacarpal, in: anchor),
            let indexKnuckle = jointWorldPosition(.indexFingerKnuckle, in: anchor),
            let indexMidBase = jointWorldPosition(.indexFingerIntermediateBase, in: anchor),
            let indexMidTip = jointWorldPosition(.indexFingerIntermediateTip, in: anchor),
            let indexTip = jointWorldPosition(.indexFingerTip, in: anchor),

            let middleBase = jointWorldPosition(.middleFingerMetacarpal, in: anchor),
            let middleKnuckle = jointWorldPosition(.middleFingerKnuckle, in: anchor),
            let middleMidBase = jointWorldPosition(.middleFingerIntermediateBase, in: anchor),
            let middleMidTip = jointWorldPosition(.middleFingerIntermediateTip, in: anchor),
            let middleTip = jointWorldPosition(.middleFingerTip, in: anchor),

            let ringBase = jointWorldPosition(.ringFingerMetacarpal, in: anchor),
            let ringKnuckle = jointWorldPosition(.ringFingerKnuckle, in: anchor),
            let ringMidBase = jointWorldPosition(.ringFingerIntermediateBase, in: anchor),
            let ringMidTip = jointWorldPosition(.ringFingerIntermediateTip, in: anchor),
            let ringTip = jointWorldPosition(.ringFingerTip, in: anchor),

            // 새끼손가락이 손바닥에서 시작되는 쪽 위치
            let littleBase = jointWorldPosition(.littleFingerMetacarpal, in: anchor),
            let littleKnuckle = jointWorldPosition(.littleFingerKnuckle, in: anchor),
            let littleMidBase = jointWorldPosition(.littleFingerIntermediateBase, in: anchor),
            let littleMidTip = jointWorldPosition(.littleFingerIntermediateTip, in: anchor),
            let littleTip = jointWorldPosition(.littleFingerTip, in: anchor),

            let thumbTip = jointWorldPosition(.thumbTip, in: anchor)
        else {
            return nil
        }

        let palmWidth = max(
            simd_distance(indexBase, littleBase),
            0.001
        )

        let palmPosition = (
            wrist +
            indexBase +
            middleBase +
            ringBase +
            littleBase
        ) / 5.0
        
        let fingerBaseCenter = (
            indexBase +
            middleBase +
            ringBase +
            littleBase
        ) / 4.0

        let wristToFingerBase = fingerBaseCenter - wrist
        let fingerDirection = normalized(wristToFingerBase)

        let characterPalmTargetPosition =
            wrist
            + wristToFingerBase * SceneConfig.palmTargetBlendFromWrist
            + fingerDirection * SceneConfig.palmTargetForwardOffset

        
        // MARK: 손바닥 방향 구분
        // 손목부터 검지까지 벡터
        let wristToIndex = normalized(indexBase - wrist)
        // 손목부터 약지까지 벡터
        let wristToLittle = normalized(littleBase - wrist)

        // 두 벡터에 모두 수직(cross)인 값 구하기
        var palmNormal = normalized(
            simd_cross(wristToLittle, wristToIndex)
        )

        // simd_cross는 순서에 따라 방향이 반대로 나올 수 있기 떄문에 필요할 경우 뒤집기
        // simd_cross(wristToLittle, wristToIndex)와 simd_cross(wristToIndex, wristToLittle)는 반대
        if side == .left && SceneConfig.flipPalmNormalForLeftHand {
            palmNormal *= -1
        }

        if side == .right && SceneConfig.flipPalmNormalForRightHand {
            palmNormal *= -1
        }

        // 위쪽 방향
        let worldUp = SIMD3<Float>(0, 1, 0)
        // palmNormal과 worldUp의 방향성이 얼마나 비슷한지 알 수 있는 값
        // 1.0 -> 손바닥이 위쪽이 / 0.0 손바닥이 옆 / -1.0 손바닥이 아래
        let palmUpDot = simd_dot(palmNormal, worldUp)

        
        // MARK: 손가락 펼침도 판정
        // 검지-중지 사이 거리
        let indexMiddleSpread = simd_distance(indexTip, middleTip) / palmWidth
        // 중지-약지 사이 거리
        let middleRingSpread = simd_distance(middleTip, ringTip) / palmWidth
        // 약지-새끼 사이 거리
        let ringLittleSpread = simd_distance(ringTip, littleTip) / palmWidth

        // 손가락 간의 거리 중 가장 작은 값 사용
        let fingerSpreadScore = min(
            indexMiddleSpread,
            middleRingSpread,
            ringLittleSpread
        )

        
        // MARK: 각 손가락 곧음
        let indexStraightness = fingerStraightness(
            joints: [
                indexBase,
                indexKnuckle,
                indexMidBase,
                indexMidTip,
                indexTip
            ]
        )

        let middleStraightness = fingerStraightness(
            joints: [
                middleBase,
                middleKnuckle,
                middleMidBase,
                middleMidTip,
                middleTip
            ]
        )

        let ringStraightness = fingerStraightness(
            joints: [
                ringBase,
                ringKnuckle,
                ringMidBase,
                ringMidTip,
                ringTip
            ]
        )

        let littleStraightness = fingerStraightness(
            joints: [
                littleBase,
                littleKnuckle,
                littleMidBase,
                littleMidTip,
                littleTip
            ]
        )

        // 네 손가락 중 가장 덜 펴진 손가락을 기준으로 함
        // 하나라도 접히면 전체 포즈가 실패하게 만들기 위함
        let fingerStraightnessScore = min(
            indexStraightness,
            middleStraightness,
            ringStraightness,
            littleStraightness
        )

        // 엄지-검지 분리
        let thumbIndexSpreadScore =
            simd_distance(thumbTip, indexTip) / palmWidth

        let palmNormalEndPosition =
            palmPosition +
            palmNormal * SceneConfig.palmNormalMarkerDistance

        // 디버그 로그
        return HandPoseDebugInfo(
            hand: side,
            palmPosition: palmPosition,
            characterPalmTargetPosition: characterPalmTargetPosition,
            palmNormal: palmNormal,
            palmNormalEndPosition: palmNormalEndPosition,

            palmUpDot: palmUpDot,
            fingerSpreadScore: fingerSpreadScore,
            fingerStraightnessScore: fingerStraightnessScore,
            thumbIndexSpreadScore: thumbIndexSpreadScore,

            isPalmFacingUpEnter: palmUpDot > SceneConfig.palmUpDotEnterThreshold,
            isPalmFacingUpExit: palmUpDot > SceneConfig.palmUpDotExitThreshold,

            isFingerSpreadEnter: fingerSpreadScore > SceneConfig.fingerSpreadEnterThreshold,
            isFingerSpreadExit: fingerSpreadScore > SceneConfig.fingerSpreadExitThreshold,

            isFingerStraightEnter: fingerStraightnessScore > SceneConfig.fingerStraightnessEnterThreshold,
            isFingerStraightExit: fingerStraightnessScore > SceneConfig.fingerStraightnessExitThreshold,

            isThumbSeparatedEnter: thumbIndexSpreadScore > SceneConfig.thumbIndexSpreadEnterThreshold,
            isThumbSeparatedExit: thumbIndexSpreadScore > SceneConfig.thumbIndexSpreadExitThreshold
        )
    }

    // MARK: 손가락 곧음 판정 로직
    private func fingerStraightness(
        joints: [SIMD3<Float>]
    ) -> Float {
        guard joints.count >= 2 else {
            return 0
        }

        guard let first = joints.first,
              let last = joints.last else {
            return 0
        }

        // 손가락 시작점에서 끝점까지 직선거리 (손가락이 굽어 있을수록 짧음)
        let directDistance = simd_distance(first, last)

        // 손가락 관절을 따라간 실제 거리 (대체로 비슷)
        var pathLength: Float = 0

        for index in 0..<(joints.count - 1) {
            pathLength += simd_distance(
                joints[index],
                joints[index + 1]
            )
        }

        guard pathLength > 0.0001 else {
            return 0
        }

        // 손가락이 얼마나 곧은지 (1에 가까울 수록 곧음)
        return directDistance / pathLength
    }

    private func jointWorldPosition(
        _ jointName: HandSkeleton.JointName,
        in hand: HandAnchor
    ) -> SIMD3<Float>? {
        guard let skeleton = hand.handSkeleton else {
            return nil
        }

        let joint = skeleton.joint(jointName)

        let worldTransform = matrix_multiply(
            hand.originFromAnchorTransform,
            joint.anchorFromJointTransform
        )

        return SIMD3<Float>(
            worldTransform.columns.3.x,
            worldTransform.columns.3.y,
            worldTransform.columns.3.z
        )
    }

    // normalized()-> 방향만 남기고 길이를 1로 설정 (벡터 길이 때문에 계산 값이 변하는 현상 방지)
    private func normalized(_ vector: SIMD3<Float>) -> SIMD3<Float> {
        let length = simd_length(vector)

        guard length > 0.0001 else {
            return .zero
        }

        return vector / length
    }
}
