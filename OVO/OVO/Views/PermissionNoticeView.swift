import SwiftUI
import UIKit

struct PermissionNoticeView: View {
    @Environment(AppModel.self) private var appModel

    @Environment(\.openURL) private var openURL
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace

    @State private var isOpeningImmersive = false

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
                isLoading: false
            ) {
                openAppSettings()
            }
        }
        .padding(24)
        .frame(width: 600, height: 600)
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }

        openURL(url)
    }
}

struct PermissionPrimaryButton: View {
    let title: String
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button {
            guard !isLoading else { return }
            action()
        } label: {
            ZStack {
                if isLoading {
                    ProgressView()
                } else {
                    Text(title)
                        .font(.title3)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .disabled(isLoading)
    }
}

#Preview("권한 거부 안내", windowStyle: .automatic) {
    let appModel = AppModel()
    appModel.handTrackingPermissionState = .denied

    return PermissionNoticeView()
        .environment(appModel)
        .frame(width: 600, height: 600)
}
