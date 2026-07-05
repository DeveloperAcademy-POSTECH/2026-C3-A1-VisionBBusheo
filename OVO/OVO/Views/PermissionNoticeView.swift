import SwiftUI
import UIKit

struct PermissionNoticeView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.scenePhase) private var scenePhase
    
    let onOpenSettings: () -> Void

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
                onOpenSettings()
            }
        }
        .padding(24)
        .frame(width: 600, height: 600)
    }
}

struct PermissionPrimaryButton: View {
    let title: LocalizedStringKey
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
