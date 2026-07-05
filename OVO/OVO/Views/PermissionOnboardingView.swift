import SwiftUI

import SwiftUI
import UIKit

struct PermissionOnboardingView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openURL) private var openURL

    @State private var isRequestingPermission = false

    var body: some View {
        Group {
            if appModel.handTrackingPermissionState.isDeniedLike {
                PermissionDeniedLayout {
                    openAppSettings()
                } continueWithoutPermission: {
                    appModel.finishPermissionOnboarding()
                }
            } else if appModel.shouldUseWorldSensingPermission {
                PermissionListLayout(
                    title: "오보와 안전하고 깊은 교감을 나누기 위해\n다음과 같은 권한 허용이 필요합니다.",
                    buttonTitle: isRequestingPermission ? "권한 확인 중" : "다음",
                    isRequesting: isRequestingPermission,
                    onNext: requestPermissionsAndContinue
                )
            } else {
                HandOnlyPermissionLayout(
                    title: "오보와 교감하기 위해서는\n손 모양 및 움직임에 대한 권한이 필요합니다.",
                    subtitle: "사용자의 손동작을 추적하여 오보와의 상호작용을 가능하게 합니다.",
                    buttonTitle: isRequestingPermission ? "권한 확인 중" : "다음",
                    isRequesting: isRequestingPermission,
                    onNext: requestPermissionsAndContinue
                )
            }
        }
        .task {
            await appModel.refreshPermissionStatus()
        }
    }

    private func requestPermissionsAndContinue() {
        Task { @MainActor in
            isRequestingPermission = true

            _ = await appModel.requestRequiredPermissions()

            isRequestingPermission = false

            // 권한이 거부되어도 앱 흐름은 계속 진행
            appModel.finishPermissionOnboarding()
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }

        openURL(url)
    }
}

private struct PermissionListLayout: View {
    let title: LocalizedStringKey
    let buttonTitle: LocalizedStringKey
    let isRequesting: Bool
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 40) {
                Text(title)
                    .font(.title)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)

                VStack(spacing: 44) {
                    PermissionItemRow(
                        imageName: "WorldTracking",
                        title: "주변 공간 인식",
                        description: "오보가 방 안의 구조를 인식하고 자연스럽게 돌아다닐 수 있도록 도와줍니다."
                    )
                    PermissionItemRow(
                        imageName: "HandTracking",
                        title: "손동작 추적",
                        description: "컨트롤러 없이 사용자의 손으로 오보와 교감할 수 있도록 도와줍니다."
                    )
                }
                Spacer()
            }
            
            PermissionPrimaryButton(
                title: buttonTitle,
                isLoading: isRequesting,
                action: onNext
            )
        }
        .padding(40)
        .frame(width: 600, height: 524)
    }
}

private struct PermissionItemRow: View {
    let imageName: String
    let title: LocalizedStringKey
    let description: LocalizedStringKey

    var body: some View {
        HStack(alignment: .center, spacing: 24) {
            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(width: 92, height: 92)

            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.title3)
                    .foregroundStyle(.primary)

                Text(description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 404, height: 92)
        }
    }
}

private struct HandOnlyPermissionLayout: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let buttonTitle: LocalizedStringKey
    let isRequesting: Bool
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.title)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .lineSpacing(9.6)
                .padding(.top, 28)

            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            Image("HandTrackingOnly")
                .resizable()
                .scaledToFit()
                .frame(width: 300, height: 225)
            
            Spacer()

            PermissionPrimaryButton(
                title: buttonTitle,
                isLoading: isRequesting,
                action: onNext
            )
            .padding(24)
        }
        .frame(width: 600, height: 600)
    }
}

private struct PermissionDeniedLayout: View {
    let openSettings: () -> Void
    let continueWithoutPermission: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("손 모양 및 움직임에 대한 권한이 없어\n오보와 상호작용할 수 없습니다.")
                .font(.title)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 28)
            
            Text("[설정 > 개인정보 보호]에서 권한을 허용해 오보와 함께 놀아보세요!")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            
            Spacer()
            
            Image("PermissionDenied")
                .resizable()
                .scaledToFit()
                .frame(width: 552, height: 225)
            
            Spacer()
            
            PermissionPrimaryButton(
                title: "권한 허용하러 가기",
                isLoading: false,
                action: openSettings
            )
        }
        .padding(24)
        .frame(width: 600, height: 600)
    }
}



#Preview(windowStyle: .automatic) {
    PermissionOnboardingView()
        .environment(AppModel())
        .frame(width: 600, height: 600)
}
