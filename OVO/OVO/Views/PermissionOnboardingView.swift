//
//  PermissionOnboardingView.swift
//  ovo_start
//
//  Created by bibi on 5/31/26.
//

import SwiftUI

struct PermissionOnboardingView: View {
    @Environment(AppModel.self) private var appModel
    @State private var isRequestingPermission = false

    var body: some View {
        VStack(alignment: .leading) {
            Text("오보와 안전하고 깊은 교감을 나누기 위해 다음과 같은 권한 허용이 필요합니다.")
                .font(.largeTitle)
                .frame(width: 500)
                .padding(.bottom, 40)
            
            Spacer()

            // 주변 공간 인식은 현재 필요하지 않아서 비활성화 해두었음
            if appModel.shouldUseWorldSensingPermission {
                HStack {
                    permissionIcon(systemName: "cube.transparent")

                    VStack(alignment: .leading) {
                        Text("주변 공간 인식")
                            .font(.title)

                        Text("오보가 방 안의 구조를 인식하고 자연스럽게 공간을 돌아다닐 수 있도록 도와줍니다.")
                            .font(.title3)
                            .fontWeight(.regular)
                            .opacity(0.7)

                        permissionStatusText(appModel.worldSensingPermissionState)
                    }
                    .padding(.leading, 20)
                    .frame(width: 350, alignment: .leading)
                }
                .padding(.bottom, 40)
            }

            HStack {
                permissionIcon(systemName: "hand.raised")

                VStack(alignment: .leading) {
                    Text("손동작 추적")
                        .font(.title)

                    Text("컨트롤러 없이 사용자의 손으로 오보와 편안하게 교감할 수 있도록 도와줍니다.")
                        .font(.title3)
                        .fontWeight(.regular)
                        .opacity(0.7)

                    permissionStatusText(appModel.handTrackingPermissionState)
                }
                .padding(.leading, 20)
                .frame(width: 400, alignment: .leading)
            }
            .padding(.bottom, 40)

            if appModel.hasDeniedRequiredPermission {
                Text(deniedPermissionMessage)
                    .font(.body)
                    .foregroundStyle(.red)
                    .padding(.bottom, 16)
            }
            
            Spacer()

            Button {
                requestPermissionsAndContinue()
            } label: {
                HStack {
                    if isRequestingPermission {
                        ProgressView()
                    }

                    Text(isRequestingPermission ? "권한 확인 중" : "다음")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity)
            .disabled(isRequestingPermission)

            if appModel.hasDeniedRequiredPermission {
                Button {
                    appModel.finishPermissionOnboarding()
                } label: {
                    Text("권한 없이 튜토리얼로 계속")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding(.top, 8)
            }
        }
        .padding(40)
        .task {
            // 화면에 처음 들어오자마자 실행되어 권한 설정이 완료되었는지 확인
            await appModel.refreshPermissionStatus()
        }
    }

    private var deniedPermissionMessage: String {
        if appModel.isWorldSensingPermissionRequired {
            return "필수 권한이 꺼져 있으면 오보와 정상적으로 상호작용할 수 없습니다. 설정에서 권한을 허용한 뒤 다시 시도해 주세요."
        }

        return "손동작 추적 권한이 꺼져 있으면 오보와 손으로 상호작용할 수 없습니다. 설정에서 권한을 허용한 뒤 다시 시도해 주세요."
    }

    private func permissionIcon(systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 56, weight: .regular))
            .frame(width: 80, height: 80)
            .foregroundStyle(.primary)
    }

    private func permissionStatusText(_ state: AppModel.PermissionState) -> some View {
        Text(state.displayText)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.top, 4)
    }

    private func requestPermissionsAndContinue() {
        Task { @MainActor in
            isRequestingPermission = true
            let canContinue = await appModel.requestRequiredPermissions()
            isRequestingPermission = false

            if canContinue {
                appModel.finishPermissionOnboarding()
            }
        }
    }
}

#Preview(windowStyle: .automatic) {
    PermissionOnboardingView()
        .environment(AppModel())
}
